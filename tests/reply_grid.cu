// Single-position experiment. Each job owns the tree below one legal
// two-ply continuation. At phase boundaries the grid propagates the top
// two levels and restricts the next round to competitive branches.
#include "../src/fen.hpp"
#include "../src/gpu.cu"
#include "../src/proof.hpp"
namespace anti {
struct Reply {
  unsigned parent, id;
};
struct Schedule {
  unsigned count, next;
  Reply jobs[MaxMoves * MaxMoves];
};
template <Backend Policy>
__global__ void replies(const Board *positions, Node *tree, State *s,
                        const Tables *lookup, unsigned *pending,
                        Schedule *queue, unsigned rounds, unsigned spread,
                        unsigned trim) {
  auto grid = cooperative_groups::this_grid();
  auto block = cooperative_groups::this_thread_block();
  unsigned work = 0, leaves = 0;
  unsigned moves = tree[0].count;
  if (!moves)
    return;
  unsigned lane = grid.thread_rank();

  __shared__ unsigned ticket;
  for (;;) {
    grid.sync();
    for (unsigned p = 1 + lane; p <= moves; p += grid.size())
      if (tree[p].count)
        propagate(tree, p);
    grid.sync();
    if (!lane) {
      propagate(tree, 0);
      ++s->batches;
      s->done = s->stop || tree[0].solved() || tree[0].proof == infinity;
      queue->count = queue->next = 0;
    }
    grid.sync();
    if (s->done)
      break;
    unsigned best = tree[0].proof;
    for (unsigned p = 1 + lane; p <= moves; p += grid.size()) {
      Node parent = tree[p];
      if (parent.solved() || parent.disproof == infinity ||
          (spread && parent.disproof > spread * static_cast<Bits>(best)))
        continue;
      for (unsigned j = parent.first; j < parent.first + parent.count; ++j) {
        auto c = tree[j];
        if (c.solved() || c.proof == infinity ||
            (trim && c.disproof > trim * static_cast<Bits>(parent.proof)))
          continue;
        queue->jobs[atomicAdd(&queue->count, 1u)] = {p, j};
      }
    }
    grid.sync();
    if (!queue->count)
      break;
    while (true) {
      if (!threadIdx.x)
        ticket = atomicAdd(&queue->next, 1u);
      block.sync();
      unsigned at = ticket;
      if (at >= queue->count)
        break;
      Reply job = queue->jobs[at];
      Board b = positions[job.id];
      for (unsigned r = 0; r < rounds; ++r) {
        if (tree[job.id].solved() || tree[job.id].proof == infinity)
          break;
        ticketRound<Policy>(block, b, tree, s, lookup, pending, blockDim.x,
                            job.id, 2, work, leaves);
      }
      block.sync();
    }
  }
  if (work)
    atomicAdd(&s->expanded, (Bits)work);
  if (leaves)
    atomicAdd(&s->tasks, (Bits)leaves);
}
// Keep the same round boundaries but end idle blocks instead of making
// every resident warp wait for the last job in each round.
__global__ void scheduleReplies(Node *tree, State *s, Schedule *q,
                                unsigned spread, unsigned trim) {
  const unsigned moves = tree[0].count;
  if (s->done)
    return;
  for (unsigned p = 1 + threadIdx.x; p <= moves; p += blockDim.x)
    if (tree[p].count)
      propagate(tree, p);
  __syncthreads();
  if (!threadIdx.x) {
    if (moves)
      propagate(tree, 0);
    ++s->batches;
    q->count = 0;
  }
  __syncthreads();
  if (!s->stop && !tree[0].solved() && tree[0].proof != infinity) {
    for (unsigned p = 1 + threadIdx.x; p <= moves; p += blockDim.x) {
      Node parent = tree[p];
      if (parent.solved() || parent.disproof == infinity ||
          (spread && parent.disproof > Bits(spread) * tree[0].proof))
        continue;
      for (unsigned j = parent.first; j < parent.first + parent.count; ++j) {
        Node c = tree[j];
        if (c.solved() || c.proof == infinity ||
            (trim && c.disproof > Bits(trim) * parent.proof))
          continue;
        q->jobs[atomicAdd(&q->count, 1u)] = {p, j};
      }
    }
  }
  __syncthreads();
  if (!threadIdx.x && !q->count)
    s->done = 1;
}
__global__ void runReplies(const Board *positions, Node *tree, State *s,
                           const Tables *lookup, unsigned *pending,
                           const Schedule *q, unsigned rounds) {
  unsigned work = 0, leaves = 0;
  for (unsigned j = blockIdx.x; j < q->count; j += gridDim.x) {
    unsigned id = q->jobs[j].id;
    for (unsigned r = 0; r < rounds; ++r) {
      if (tree[id].solved() || tree[id].proof == infinity)
        break;
      ticketRound<Backend::negamax>(cooperative_groups::this_thread_block(),
                                    positions[id], tree, s, lookup, pending,
                                    blockDim.x, id, 2, work, leaves);
    }
  }
  if (work)
    atomicAdd(&s->expanded, (Bits)work);
  if (leaves)
    atomicAdd(&s->tasks, (Bits)leaves);
}
} // namespace anti
int main(int argc, char **argv) {
  if (argc < 7)
    throw std::runtime_error(
        "backend threads rounds spread trim budget < positions.fen");
  std::string mode = argv[1];
  unsigned width = std::stoul(argv[2]), rounds = std::stoul(argv[3]),
           spread = std::stoul(argv[4]), trim = std::stoul(argv[5]),
           budget = std::stoul(argv[6]);
  if (!width || !rounds || rounds > 128 || width > 256 || budget < 10000 ||
      budget > 1000000000)
    return 1;
  auto kernel = replies<Backend::negamax>;
  if (mode == "counter")
    kernel = replies<Backend::counter>;
  else if (mode != "negamax" && mode != "cpu" && mode != "split")
    return 1;
  DeviceArena arena;
  arena.prepare(budget);
  arena.resizePending(budget);
  Schedule *queue;
  check(cudaMalloc(&queue, sizeof(Schedule)));
  int sm, per;
  check(cudaDeviceGetAttribute(&sm, cudaDevAttrMultiProcessorCount, 0));
  check(cudaOccupancyMaxActiveBlocksPerMultiprocessor(&per, kernel, width, 0));
  unsigned blocks = std::min(512, sm * per);
  if (argc > 7)
    blocks = std::clamp(unsigned(std::stoul(argv[7])), 1u, blocks);
  std::vector<Node> host(DeviceArena::packLimit);
  std::string fen;
  // Construct the two-ply prefix with the independent antichess rules.
  // Every GPU job starts from its own full position.
  constexpr unsigned maxPrefix = 1 + MaxMoves + MaxMoves * MaxMoves;
  std::vector<Node> prefix(maxPrefix);
  std::vector<Board> boards(maxPrefix);
  Board *positions;
  check(cudaMalloc(&positions, maxPrefix * sizeof(Board)));
  Dfpn cpu;
  unsigned i = 0;
  while (std::getline(std::cin, fen)) {
    auto pos = parse(fen);
    std::istringstream fields(fen);
    std::string word;
    int clock = 0;
    fields >> word >> word >> word >> word >> clock;
    Board root(pos);
    using Time = std::chrono::steady_clock;
    auto start = Time::now();
    State state{};
    const Node *proof = host.data();
    unsigned count = 0;
    if (mode == "cpu") {
      cpu.solve(root, budget, width);
      state.used = cpu.used.load();
      state.expanded = 1;
      for (auto &w : cpu.workers)
        state.expanded += w.expanded;
      proof = cpu.storage.get();
      if (proof->solved())
        count = std::min(budget, state.used);
    } else {
      arena.prepare(budget);
      unsigned used = 1;
      auto add = [&](unsigned index, Position p) {
        Node &n = prefix[index];
        auto list = legal(p);
        bool enemy = false;
        for (auto piece : p.squares)
          if (piece && color(piece) != p.side)
            enemy = true;
        if (!enemy || !list.count) {
          terminal(n, enemy ? 0 : -1);
          return;
        }
        n.first = used;
        n.count = list.count;
        n.disproof = list.count;
        for (int j = 0; j < list.count; j++) {
          Move m = list.items[j];
          prefix[used] = Node{.move = m};
          boards[used++] = Board(play(p, m));
        }
      };
      prefix[0] = Node{};
      boards[0] = root;
      add(0, pos);
      for (int p = 1; p <= prefix[0].count; ++p)
        add(p, play(pos, prefix[p].move));
      if (used > budget)
        throw std::runtime_error("prefix exceeds budget");
      state.used = used;
      state.limit = budget;
      state.expanded = 1 + prefix[0].count;
      check(cudaMemcpy(arena.state, &state, sizeof(state),
                       cudaMemcpyHostToDevice));
      check(cudaMemcpy(arena.tree, prefix.data(), used * sizeof(Node),
                       cudaMemcpyHostToDevice));
      check(cudaMemcpy(positions, boards.data(), used * sizeof(Board),
                       cudaMemcpyHostToDevice));
      void *args[] = {&positions,    &arena.tree,    &arena.state,
                      &arena.lookup, &arena.pending, &queue,
                      &rounds,       &spread,        &trim};
      if (mode == "split") {
        unsigned done = 0;
        while (!done) {
          for (int step = 0; step < 8; step++) {
            scheduleReplies<<<1, 128>>>(arena.tree, arena.state, queue, spread,
                                        trim);
            runReplies<<<blocks, width>>>(positions, arena.tree, arena.state,
                                          arena.lookup, arena.pending, queue,
                                          rounds);
          }
          check(cudaGetLastError());
          check(cudaMemcpy(&done, &arena.state->done, sizeof(done),
                           cudaMemcpyDeviceToHost));
        }
      } else
        check(cudaLaunchCooperativeKernel((void *)kernel, blocks, width, args));
      packStrategy<<<1, 128>>>(arena.tree, arena.packed, DeviceArena::packLimit,
                               arena.pending, budget);
      check(cudaGetLastError());
      check(cudaMemcpy(&count, arena.pending, sizeof(count),
                       cudaMemcpyDeviceToHost));
      if (count > host.size())
        throw std::runtime_error("certificate overflow");
      if (count)
        check(cudaMemcpy(host.data(), arena.packed, count * sizeof(Node),
                         cudaMemcpyDeviceToHost));
      check(cudaMemcpy(&state, arena.state, sizeof(State),
                       cudaMemcpyDeviceToHost));
    }
    char result = '?';
    size_t checked = 0;
    if (count) {
      Verifier v{{proof, count}};
      std::ostringstream out;
      try {
        v.check(0, pos, clock, out);
        result = proof->proof ? 'L' : 'W';
        checked = v.checked;
      } catch (const DrawRisk &) {
      }
    }
    double ms =
        std::chrono::duration<double, std::milli>(Time::now() - start).count();
    std::cout << mode << "," << width << "," << rounds << "," << spread << ","
              << trim << "," << i++ << "," << result << "," << ms << ","
              << std::min(budget, state.used) << "," << state.expanded << ","
              << state.batches << "," << checked << std::endl;
  }
}
