#include "antichess.hpp"
#include <algorithm>
#include <cuda_runtime.h>
#include <stdexcept>
#include <vector>
using namespace anti;
void check(cudaError_t status) {
  if (status != cudaSuccess)
    throw std::runtime_error(cudaGetErrorString(status));
}
#include "board.hpp"
__global__ void search_moves(const Board *input, Expansion *output,
                             const Tables *lookup, int n, bool follow) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i < n)
    frontier(input[i], *lookup, output[i], follow);
}
void gpu_expand(const Board *boards, Expansion *result, int n, bool follow) {
  struct Workspace {
    Board *input = nullptr;
    Expansion *output = nullptr;
    Tables *lookup = nullptr;
    Workspace() {
      check(cudaMallocHost(&input, 65536 * sizeof(Board)));
      check(cudaMallocHost(&output, 65536 * sizeof(Expansion)));
      check(cudaMalloc(&lookup, sizeof(Tables)));
      check(
          cudaMemcpy(lookup, &tables, sizeof(Tables), cudaMemcpyHostToDevice));
    }
    ~Workspace() {
      cudaFreeHost(input);
      cudaFreeHost(output);
      cudaFree(lookup);
    }
  };
  static Workspace ws;
  std::copy_n(boards, n, ws.input);
  search_moves<<<(n + 127) / 128, 128>>>(ws.input, ws.output, ws.lookup, n,
                                         follow);
  check(cudaGetLastError());
  check(cudaDeviceSynchronize());
  std::copy_n(ws.output, n, result);
}

#include "tree.hpp"
#include <cooperative_groups.h>
#include <cuda/atomic>
namespace anti {
namespace {
struct State {
  unsigned used, limit, stop;
  unsigned long long expanded, hits;
  Bits active;
  unsigned sizes[129], nextCount, done;
};
// A block owns a root move, and each lane owns a legal reply. Only the
// allocator and completion flags are shared between blocks.
template <int Capacity>
__device__ bool storeMoves(Node *tree, State *state, unsigned id,
                           const MoveBuffer<Capacity> &list) {
  Node &n = tree[id];
  if (list.count <= 0) {
    terminal(n, list.count);
    return true;
  }
  if (list.count > Capacity) {
    atomicExch(&state->stop, 1);
    return false;
  }
  unsigned start = atomicAdd(&state->used, list.count);
  if (start + list.count > state->limit) {
    atomicExch(&state->stop, 1);
    return false;
  }
  for (int j = 0; j < list.count; j++) {
    Node child{};
    child.move = list.moves[j];
    tree[start + j] = child;
  }
  n.first = start;
  n.count = list.count;
  n.disproof = list.count;
  return true;
}
__device__ __noinline__ bool wide(Node *tree, State *state, unsigned id,
                                  const Board &b, const Tables &lookup) {
  MoveBuffer<MaxMoves> list;
  expand(b, lookup, list);
  return storeMoves(tree, state, id, list);
}
__device__ bool grow(Node *tree, State *state, unsigned id, const Board &b,
                     const Tables &lookup) {
  Expansion list;
  expand(b, lookup, list);
  if (list.count > 64)
    return wide(tree, state, id, b, lookup);
  return storeMoves(tree, state, id, list);
}
__global__ void initialize(Board root, Node *tree, State *state,
                           const Tables *lookup) {
  tree[0] = Node{};
  state->used = 1;
  state->expanded = 1;
  grow(tree, state, 0, root, *lookup);
  state->active =
      tree[0].count && tree[0].count <= 64 ? ~0ULL >> (64 - tree[0].count) : 0;
}
// Retain the selected path across expansions. Once a subtree returns the
// same pair of numbers its ancestors would all select it again.
__device__ unsigned explore(Node *tree, State *state, unsigned id, Board board,
                            const Tables &lookup, int parity, unsigned steps) {
  unsigned path[128];
  Board positions[128];
  positions[0] = board;
  int depth = 0;
  unsigned work = 0;
  for (unsigned j = 0; j < steps; j++) {
    if (atomicAdd(&state->stop, 0))
      break;
    while (tree[id].count) {
      if (depth == 128) {
        atomicExch(&state->stop, 1);
        return work;
      }
      path[depth] = id;
      positions[depth++] = board;
      const Node &n = tree[id];
      unsigned best = infinity, index = n.first;
      for (unsigned i = n.first; i < n.first + n.count; i++) {
        auto &child = tree[i];
        if (child.solved())
          continue;
        unsigned score = (depth + parity) % 2 ? child.disproof : child.proof;
        if (score < best) {
          best = score;
          index = i;
        }
      }
      if (best == infinity) {
        atomicExch(&state->stop, 1);
        return work;
      }
      board = board.after(tree[index].move);
      id = index;
    }
    work++;
    while (grow(tree, state, id, board, lookup) && tree[id].count == 1 &&
           depth < 128) {
      path[depth] = id;
      positions[depth++] = board;
      id = tree[id].first;
      board = board.after(tree[id].move);
      work++;
    }
    while (depth) {
      id = path[--depth];
      unsigned proof = tree[id].proof, disproof = tree[id].disproof;
      propagate(tree, id);
      if (tree[id].proof == proof && tree[id].disproof == disproof)
        break;
    }
    if (tree[id].solved() || !tree[id].count)
      break;
    if (tree[id].count)
      board = positions[depth];
  }
  return work;
}
HD inline Bits choose(const Node *tree) {
  unsigned cutoff = tree[0].proof + tree[0].proof / 4;
  Bits mask = 0;
  for (int i = 0; i < tree[0].count; i++) {
    auto &child = tree[i + 1];
    if (!child.solved() && child.disproof <= cutoff)
      mask |= bit(i);
  }
  return mask;
}
// Reuse the same subtree worker in a cooperative grid or a host-issued wave.
__global__ void workers(Board root, Node *tree, State *state,
                        const Tables *lookup, unsigned steps, bool persistent) {
  auto grid = cooperative_groups::this_grid();
  unsigned group = blockIdx.x, lane = threadIdx.x;
  unsigned work = 0;
  // Follow compulsory single replies before partitioning work. Otherwise
  // a single capture would serialize a whole block for the rest of search.
  __shared__ unsigned prefix[32], length;
  __shared__ unsigned branch;
  __shared__ unsigned cutoff;
  if (state->active & bit(group)) {
    if (!lane) {
      length = 0;
      branch = group + 1;
      Board board = root.after(tree[branch].move);
      while (true) {
        Node &n = tree[branch];
        if (!n.count && !n.solved()) {
          grow(tree, state, branch, board, *lookup);
          work++;
        }
        if (n.count > 64)
          atomicExch(&state->stop, 1);
        if (n.count != 1 || length == 32)
          break;
        prefix[length++] = branch;
        branch = n.first;
        board = board.after(tree[branch].move);
      }
    }
  }
  __syncthreads();
  do {
    if (state->active & bit(group)) {
      Node &parent = tree[branch];
      if (!lane) {
        unsigned best = infinity;
        for (unsigned i = parent.first; i < parent.first + parent.count; ++i) {
          if (!tree[i].solved())
            best = smaller(best, length % 2 ? tree[i].disproof : tree[i].proof);
        }
        cutoff = best + best / 4;
      }
      __syncthreads();
      if (lane < parent.count) {
        unsigned reply = parent.first + lane;
        if ((length % 2 ? tree[reply].disproof : tree[reply].proof) <= cutoff) {
          Board board = root;
          for (unsigned j = 0; j < length; j++)
            board = board.after(tree[prefix[j]].move);
          board = board.after(parent.move).after(tree[reply].move);
          if (!tree[reply].solved())
            work += explore(tree, state, reply, board, *lookup, length, steps);
        }
      }
      __syncthreads();
      if (!lane) {
        if (parent.count)
          propagate(tree, branch);
        for (int j = int(length) - 1; j >= 0; j--)
          propagate(tree, prefix[j]);
      }
    }
    if (persistent) {
      grid.sync();
      if (!group && !lane) {
        if (tree[0].count > 64)
          state->stop = 1;
        if (tree[0].count)
          propagate(tree, 0);
        state->active = (state->stop || tree[0].solved()) ? 0 : choose(tree);
      }
      grid.sync();
    }
  } while (persistent && state->active);
  if (work)
    atomicAdd(&state->expanded, (unsigned long long)work);
}
// The work queue holds selected positions, never private search stacks.
// Tasks at a depth are disjoint. After the last expansion a reverse sweep
// commits one update per selected parent, with a barrier between depths.
struct Task {
  Board board;
  unsigned id, quota;
};
// Each incoming edge keeps its own move. Canonical nodes own child ranges.
// Equal ply is required so even repeated boards cannot create back edges.
struct Link {
  unsigned owner, visited, head, next;
};
struct Graph {
  Link *links = nullptr;
  Board *keys = nullptr;
  unsigned *slots = nullptr;
  unsigned mask = 0;

  __device__ unsigned bind(unsigned id, Board b, unsigned depth, State *state) {
    Link &edge = links[id];
    if (edge.owner)
      return edge.owner - 1;
    b.turn += 2 * depth;
    Bits h = b.side[0] ^ (b.side[1] * 0x9e3779b97f4a7c15ULL);
    for (int k = 1; k <= 6; ++k)
      h = (h ^ b.pieces[k]) * 0x517cc1b727220a95ULL;
    h ^= (Bits(b.turn + 131 * (b.ep + 1)) * 0x9e3779b97f4a7c15ULL);
    keys[id] = b;
    unsigned start = unsigned(h ^ (h >> 32));
    for (unsigned j = 0; j < 8; ++j) {
      cuda::atomic_ref<unsigned, cuda::thread_scope_device> slot(
          slots[(start + j) & mask]);
      unsigned value = 0;
      if (slot.compare_exchange_strong(value, id + 1,
                                       cuda::memory_order_acq_rel))
        break;
      unsigned other = value - 1;
      const Board &key = keys[other];
      bool equal = key.turn == b.turn && key.ep == b.ep &&
                   key.side[0] == b.side[0] && key.side[1] == b.side[1];
      for (int k = 1; k <= 6 && equal; ++k)
        equal = key.pieces[k] == b.pieces[k];
      if (equal) {
        edge.next = atomicExch(&links[other].head, id);
        edge.owner = value;
        atomicAdd(&state->hits, 1ULL);
        return other;
      }
    }
    // Bounded probing can miss reuse, never assume a match on collision.
    edge.owner = id + 1;
    return id;
  }
  __device__ void publish(Node *tree, unsigned id) {
    for (unsigned i = links[id].head; i; i = links[i].next) {
      Move move = tree[i].move;
      tree[i] = tree[id];
      tree[i].move = move;
    }
  }
};
template <bool Shared>
__global__ void wavefront(Board root, Node *tree, State *state,
                          const Tables *lookup, Task *queue, unsigned *history,
                          unsigned width, Graph graph) {
  auto grid = cooperative_groups::this_grid();
  auto &sizes = state->sizes;
  auto &nextCount = state->nextCount;
  auto &done = state->done;
  unsigned lane = blockIdx.x * blockDim.x + threadIdx.x;
  unsigned work = 0, round = 0;
  do {
    ++round;
    if (!lane) {
      queue[0] = {root, 0, width};
      sizes[0] = (tree[0].solved() || state->stop) ? 0 : 1;
    }
    grid.sync();
    unsigned depth = 0;
    while (sizes[depth]) {
      if (!lane)
        nextCount = 0;
      grid.sync();
      Task *current = queue + (depth % 2) * width;
      Task *next = queue + ((depth + 1) % 2) * width;
      for (unsigned i = lane; i < sizes[depth]; i += blockDim.x * gridDim.x) {
        Task task = current[i];
        unsigned id = task.id;
        unsigned &saved = history[depth * width + i];
        saved = ~0u;
        constexpr unsigned publishOnly = 1u << 31;
        if constexpr (Shared) {
          id = graph.bind(id, task.board, depth, state);
          if (atomicExch(&graph.links[id].visited, round) == round)
            continue;
          saved = id | publishOnly;
          if (tree[id].solved())
            continue;
          if (tree[id].count) {
            propagate(tree, id);
            if (tree[id].solved())
              continue;
          }
        }
        Node &node = tree[id];
        if (!node.count) {
          unsigned forced[12], length = 0;
          while (true) {
            ++work;
            if (!grow(tree, state, id, task.board, *lookup) ||
                tree[id].count != 1 || length == 12)
              break;
            forced[length++] = id;
            id = tree[id].first;
            task.board = task.board.after(tree[id].move);
          }
          while (length)
            propagate(tree, forced[--length]);
          continue;
        }
        if (depth == 127) {
          // The horizon contributes no finite proof in either direction.
          node.proof = node.disproof = infinity;
          continue;
        }
        unsigned best = infinity, choices = 0;
        for (unsigned j = node.first; j < node.first + node.count; j++) {
          const Node &child = tree[j];
          if (child.solved())
            continue;
          unsigned cost = depth % 2 ? child.proof : child.disproof;
          if (cost < best) {
            best = cost;
            choices = 0;
          }
          choices += cost == best;
        }
        if (best == infinity) {
          node.proof = node.disproof = infinity;
          continue;
        }
        if (!choices) {
          atomicExch(&state->stop, 1);
          continue;
        }
        saved = id;
        unsigned take = smaller(choices, task.quota);
        unsigned slot = atomicAdd(&nextCount, take);
        for (unsigned j = node.first; j < node.first + node.count && take;
             j++) {
          const Node &child = tree[j];
          if (child.solved() ||
              (depth % 2 ? child.proof : child.disproof) != best)
            continue;
          unsigned share = task.quota / take;
          next[slot++] = {task.board.after(child.move), j, share};
          task.quota -= share;
          --take;
        }
      }
      grid.sync();
      if (!lane)
        sizes[depth + 1] = nextCount;
      grid.sync();
      ++depth;
    }
    while (depth) {
      --depth;
      for (unsigned i = lane; i < sizes[depth]; i += blockDim.x * gridDim.x) {
        unsigned id = history[depth * width + i];
        if (id == ~0u)
          continue;
        if (!(id & (1u << 31)))
          propagate(tree, id);
        if constexpr (Shared)
          graph.publish(tree, id & ~(1u << 31));
      }
      grid.sync();
    }
    if (!lane)
      done = tree[0].solved() || state->stop ||
             (tree[0].proof == infinity && tree[0].disproof == infinity);
    grid.sync();
  } while (!done);
  if (work)
    atomicAdd(&state->expanded, (unsigned long long)work);
}
struct DeviceArena {
  Graph graph{};
  unsigned graphCapacity = 0;
  void resetGraph(unsigned budget) {
    if (budget > graphCapacity) {
      check(cudaFree(graph.links));
      check(cudaFree(graph.keys));
      check(cudaFree(graph.slots));
      graph = {};
      graphCapacity = 0;
      unsigned size = 1;
      while (size < budget && size < (1u << 23))
        size *= 2;
      graph.mask = size - 1;
      check(cudaMalloc(&graph.links, sizeof(Link) * budget));
      check(cudaMalloc(&graph.keys, sizeof(Board) * budget));
      check(cudaMalloc(&graph.slots, sizeof(unsigned) * size));
      graphCapacity = budget;
    }
    check(cudaMemset(graph.links, 0, sizeof(Link) * budget));
    check(cudaMemset(graph.slots, 0, sizeof(unsigned) * (graph.mask + 1)));
  }
  Task *queue = nullptr;
  unsigned *history = nullptr;
  unsigned width = 0;
  void resizeQueue(unsigned size) {
    if (width >= size)
      return;
    check(cudaFree(queue));
    queue = nullptr;
    check(cudaFree(history));
    history = nullptr;
    width = 0;
    check(cudaMalloc(&queue, 2 * size * sizeof(Task)));
    check(cudaMalloc(&history, 128 * size * sizeof(unsigned)));
    width = size;
  }
  Node *tree = nullptr;
  Tables *lookup = nullptr;
  State *state = nullptr;
  unsigned capacity = 0;
  DeviceArena() {
    check(cudaMalloc(&lookup, sizeof(Tables)));
    check(cudaMemcpy(lookup, &tables, sizeof(Tables), cudaMemcpyHostToDevice));
    check(cudaMalloc(&state, sizeof(State)));
  }
  ~DeviceArena() {
    cudaFree(graph.links);
    cudaFree(graph.keys);
    cudaFree(graph.slots);
    cudaFree(queue);
    cudaFree(history);
    cudaFree(tree);
    cudaFree(lookup);
    cudaFree(state);
  }
  void prepare(unsigned budget) {
    if (capacity < budget) {
      check(cudaFree(tree));
      tree = nullptr;
      capacity = 0;
      check(cudaMalloc(&tree, sizeof(Node) * budget));
      capacity = budget;
    }
    State init{};
    init.limit = budget;
    check(cudaMemcpy(state, &init, sizeof(State), cudaMemcpyHostToDevice));
  }
};
} // namespace
Result device_solve(Board root, unsigned budget, bool hybrid, bool wave,
                    unsigned steps, bool graph) {
  wave |= graph;
  static DeviceArena arena;
  arena.prepare(budget);
  if (graph)
    arena.resetGraph(budget);
  auto tree = arena.tree;
  auto state = arena.state;
  static std::vector<Node> host;
  if (host.size() < 65)
    host.resize(65);
  State summary{};
  if (wave)
    arena.resizeQueue(steps);
  initialize<<<1, 1>>>(root, tree, state, arena.lookup);
  check(cudaGetLastError());
  bool persistent = !hybrid;
  void *args[] = {&root, &tree, &state, &arena.lookup, &steps, &persistent};
  if (!hybrid) {
    if (wave) {
      void *waveArgs[] = {&root,        &tree,          &state, &arena.lookup,
                          &arena.queue, &arena.history, &steps, &arena.graph};
      check(cudaLaunchCooperativeKernel(
          graph ? (void *)wavefront<true> : (void *)wavefront<false>,
          std::min(16u, (steps + 255) / 256), 256, waveArgs));
      check(cudaGetLastError());
    } else
      check(cudaLaunchCooperativeKernel((void *)workers, 64, 64, args));
    check(cudaDeviceSynchronize());
    check(cudaMemcpy(&summary, state, sizeof(State), cudaMemcpyDeviceToHost));
    check(cudaMemcpy(host.data(), tree, sizeof(Node), cudaMemcpyDeviceToHost));
  } else {
    for (;;) {
      check(cudaMemcpy(&summary, state, sizeof(State), cudaMemcpyDeviceToHost));
      check(cudaMemcpy(host.data(), tree, sizeof(Node) * std::min(65u, budget),
                       cudaMemcpyDeviceToHost));
      if (host[0].count > 64)
        break;
      if (host[0].count)
        propagate(host.data(), 0);
      if (summary.stop || host[0].solved())
        break;
      summary.active = choose(host.data());
      if (!summary.active)
        break;
      check(cudaMemcpy(&state->active, &summary.active, sizeof(Bits),
                       cudaMemcpyHostToDevice));
      check(cudaLaunchCooperativeKernel((void *)workers, 64, 64, args));
      check(cudaGetLastError());
    }
  }
  unsigned used = std::min(budget, summary.used);
  if (host[0].solved() && used > 1) {
    if (host.size() < used)
      host.resize(used);
    check(cudaMemcpy(host.data() + 1, tree + 1, (used - 1) * sizeof(Node),
                     cudaMemcpyDeviceToHost));
  }
  return {host.data(), size_t(summary.expanded), used, size_t(summary.hits)};
}
} // namespace anti
