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
#ifdef LEAF_CACHE
#include "leaf_cuda.cuh"
#endif
#include <cooperative_groups.h>
#include <cuda/atomic>
namespace anti {
namespace {
struct State {
  unsigned used, limit, stop, batches;
  unsigned long long levels, tasks;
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
// A frontier task owns a fresh, disjoint leaf. Run several thresholded
// DFPN expansions before returning its numbers to the grid. Stopping mid-
// iteration leaves a partial tree that the next wave can descend normally.
__device__ __noinline__ unsigned localDfpn(Node *tree, State *state,
                                           unsigned id, Board board,
                                           const Tables &lookup,
                                           unsigned budget) {
  struct Frame {
    Board board;
    unsigned id, phi, delta;
  };
  Frame stack[16];
  unsigned depth = 0, work = 0, phi = infinity, delta = infinity;
  while (true) {
    Node &n = tree[id];
    if (!n.count && !n.solved()) {
      ++work;
      if (!grow(tree, state, id, board, lookup))
        break;
      if (n.count != 1 && !--budget)
        break;
    }
    if (!n.solved() && n.proof < phi && n.disproof < delta) {
      if (depth == 16)
        break;
      unsigned best = infinity, second = infinity, pick = n.first;
      for (unsigned j = n.first; j < n.first + n.count; ++j) {
        unsigned cost = tree[j].disproof;
        if (cost < best) {
          second = best;
          best = cost;
          pick = j;
        } else
          second = smaller(second, cost);
      }
      if (best == infinity)
        break;
      stack[depth++] = {board, id, phi, delta};
      unsigned nextPhi = delta - n.disproof + tree[pick].proof;
      delta = smaller(phi, second + 1);
      phi = nextPhi;
      board = board.after(tree[pick].move);
      id = pick;
      continue;
    }
    if (!depth)
      break;
    auto parent = stack[--depth];
    id = parent.id;
    board = parent.board;
    phi = parent.phi;
    delta = parent.delta;
    propagate(tree, id);
  }
  while (depth)
    propagate(tree, stack[--depth].id);
  return work;
}
template <bool Shared, bool Burst = false>
__global__ void wavefront(Board root, Node *tree, State *state,
                          const Tables *lookup, Task *queue, unsigned *history,
                          unsigned width, Graph graph, unsigned burst) {
  auto grid = cooperative_groups::this_grid();
  auto &sizes = state->sizes;
  auto &nextCount = state->nextCount;
  auto &done = state->done;
  unsigned lane = blockIdx.x * blockDim.x + threadIdx.x;
  unsigned work = 0, round = 0;
  do {
    ++round;
    if (!lane) {
      ++state->batches;
      queue[0] = {root, 0, width};
      sizes[0] = (tree[0].solved() || state->stop) ? 0 : 1;
    }
    grid.sync();
    unsigned depth = 0;
    while (sizes[depth]) {
      if (!lane) {
        nextCount = 0;
        ++state->levels;
        state->tasks += sizes[depth];
      }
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
          if constexpr (Burst) {
            work += localDfpn(tree, state, id, task.board, *lookup, burst);
            continue;
          }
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
// Squares currently attacked by the opponent. A move onto one offers a
// capture but may leave other captures available. This hint only orders
// moves. The search still expands and verifies from the actual child board.
__device__ void offers(Node *tree, unsigned id, const Board &b,
                       const Tables &tab) {
  const Node n = tree[id];
  if (n.count < 2)
    return;
  Bits targets = offerTargets(b, tab);
  for (unsigned i = n.first; i < n.first + n.count; ++i)
    tree[i].offer = bool(bit(tree[i].move.to) & targets);
}
__host__ __device__ constexpr bool hinted(Backend b) {
  return b == Backend::offers || b == Backend::counter;
}
template <Backend Policy>
__device__ __forceinline__ unsigned priority(const Node &n, unsigned ply) {
  // Group finite costs by their highest set bit to keep more lanes
  // exploring distinct paths. Preserve the horizon sentinel exactly.
  if constexpr (Policy == Backend::bands)
    return n.disproof == infinity ? infinity : 32u - __clz(n.disproof);
  unsigned cost = Policy == Backend::counter || Policy == Backend::negamax ||
                          Policy == Backend::adaptive ||
                          Policy == Backend::material || ply % 2 == 0
                      ? n.disproof
                      : n.proof;
  if constexpr (!hinted(Policy))
    return cost;
  return cost == infinity ? 2 * infinity : 2 * cost + unsigned(!n.offer);
}
// Consecutive lanes start at the same node. Split their interval among
// equally promising moves. A single lane expands each distinct leaf.
// A countdown per fork lets the last completed child update its parent.
// The grid synchronizes by batch, never by tree depth.
template <Backend Policy = Backend::tickets, class Group,
          class Cache = std::nullptr_t>
__device__ __forceinline__ void
ticketRound(Group grid, Board root, Node *tree, State *state,
            const Tables *lookup, unsigned *pending, unsigned width,
            unsigned anchor, unsigned parity, unsigned &work, unsigned &leaves,
            Cache cache = nullptr, unsigned offerLimit = 128) {
  unsigned lane = grid.thread_rank();
  unsigned path[128];
#ifdef FAST_TICKETS
  // Mark single-owner edges in the lane-local path when the arena has
  // a spare bit. Shared-cache paths must retain plain indices.
  const unsigned solo = std::is_same_v<Cache, std::nullptr_t> &&
                        state->limit <= 0x80000000u ? 0x80000000u : 0u;
#endif
  unsigned rank = lane, quota = width, id = anchor, depth = 0;
  Board board = root;
#ifdef LEAF_CACHE
  bool fresh = false;
#endif
  auto advance = [&](Move move) {
#ifdef LEAF_CACHE
    fresh = (board.pieces[Pawn] & bit(move.from)) ||
            (board.side[1 - board.turn] & bit(move.to));
#endif
    board = board.after(move);
  };
  bool active = lane < width;
  bool horizon = false;
  while (active && tree[id].count) {
    const Node &n = tree[id];
    if (depth + parity == 127) {
      horizon = true;
      break;
    }
    constexpr unsigned cap = !hinted(Policy) ? infinity : 2 * infinity;
#ifdef FAST_TICKETS
    // A forced move preserves the entire lane interval. No pending counter
    // is needed because exactly one descendant returns through this edge.
    if (n.count == 1) {
      const Node &child = tree[n.first];
      if (child.solved() || priority<Policy>(child, depth + parity) >= cap) {
        horizon = true;
        break;
      }
      if (!solo && !rank)
        pending[id] = 1;
      path[depth++] = id | solo;
      id = n.first;
      advance(child.move);
      continue;
    }
    unsigned firstBest = n.first;
#endif
    unsigned best = cap, choices = 0;
    for (unsigned j = n.first; j < n.first + n.count; ++j) {
      const Node &c = tree[j];
      if (c.solved())
        continue;
      unsigned cost = priority<Policy>(c, depth + parity);
      if (cost < best) {
        best = cost;
#ifdef FAST_TICKETS
        firstBest = j;
#endif
        choices = 0;
      }
      choices += cost == best;
    }
    if (best == cap) {
      horizon = true;
      break;
    }
    unsigned take = smaller(choices, quota);
#ifdef FAST_TICKETS
    if (take == 1) {
      if (!solo && !rank)
        pending[id] = 1;
      path[depth++] = id | solo;
      id = firstBest;
      advance(tree[id].move);
      continue;
    }
#endif
    if (!rank)
      pending[id] = take;
    // Partition exactly as wavefront does: the last children get the
    // remainder.
    unsigned share = quota / take, split = (take - quota % take) * share;
    unsigned target;
    if (rank < split) {
      target = rank / share;
      rank %= share;
    } else {
      target = split / share + (rank - split) / (share + 1);
      rank = (rank - split) % (share + 1);
      ++share;
    }
    quota = share;
#ifdef FAST_TICKETS
    unsigned next = firstBest;
#else
    unsigned next = n.first;
#endif
    for (; next < n.first + n.count; ++next) {
      const Node &c = tree[next];
      if (!c.solved() && priority<Policy>(c, depth + parity) == best &&
          !target--)
        break;
    }
    path[depth++] = id;
    id = next;
    advance(tree[id].move);
  }
  active = active && !rank;
  leaves += active;
  // Nobody may publish a changed estimate while another lane is selecting.
  grid.sync();
  if (active) {
    if (horizon)
      tree[id].proof = tree[id].disproof = infinity;
    else {
      unsigned forced[12], length = 0;
      while (true) {
        if constexpr (!std::is_same_v<Cache, std::nullptr_t>)
          if (cache.find(board, tree[id]))
            break;
#ifdef LEAF_CACHE
        if ((fresh || allowQuietLeaves) && findLeaf(board, tree[id])) {
          atomicAdd(&state->hits, 1ULL);
          break;
        }
#endif
        ++work;
        if (!grow(tree, state, id, board, *lookup) || tree[id].count != 1 ||
            length == 12)
          break;
        forced[length++] = id;
        id = tree[id].first;
        advance(tree[id].move);
      }
      if constexpr (Policy == Backend::material || Policy == Backend::bands) {
        Node &n = tree[id];
        if (n.count && !n.solved()) {
          unsigned a = shedCost(board.side[board.turn], 6),
                   d = shedCost(board.side[1 - board.turn], 6);
          n.proof = a;
          n.disproof = n.count * d;
          for (unsigned j = n.first; j < n.first + n.count; ++j) {
            tree[j].proof = d;
            tree[j].disproof = a;
          }
        }
      }
      if constexpr (hinted(Policy))
        if (!tree[id].solved() && depth + length < offerLimit)
          offers(tree, id, board, *lookup);
      if constexpr (!std::is_same_v<Cache, std::nullptr_t>) {
        if (depth + length <= 8 && tree[id].count > 1)
          cache.seed(board, tree[id]);
      }
      while (length)
        propagate(tree, forced[--length]);
    }
    while (depth) {
      unsigned parent = path[--depth];
#ifdef FAST_TICKETS
      bool single = (parent & solo) != 0;
      parent &= ~solo;
      if (!single)
#endif
      {
        cuda::atomic_ref<unsigned, cuda::thread_scope_device> count(
            pending[parent]);
        if (count.fetch_sub(1, cuda::memory_order_acq_rel) != 1)
          break;
      }
      propagate(tree, parent);
      if constexpr (!std::is_same_v<Cache, std::nullptr_t>) {
        if (cache.wants(tree[parent], depth)) {
          Board b = root;
          for (unsigned k = 1; k <= depth; ++k)
            b = b.after(tree[path[k]].move);
          cache.publish(b, tree[parent]);
        }
      }
    }
  }
  grid.sync();
}
template <Backend Policy>
__global__ void tickets(Board root, Node *tree, State *state,
                        const Tables *lookup, unsigned *pending,
                        unsigned width) {
  auto grid = cooperative_groups::this_grid();
  unsigned lane = blockIdx.x * blockDim.x + threadIdx.x;
  unsigned work = 0, leaves = 0;
  if constexpr (hinted(Policy)) {
    if (!lane)
      offers(tree, 0, root, *lookup);
    grid.sync();
  }
  do {
    unsigned quota = state->stop || tree[0].solved() ? 0 : width;
    if constexpr (Policy == Backend::adaptive) {
      // Grow after the cheap early probes. Taper speculation as the arena
      // fills.
      unsigned used = smaller(state->used, state->limit);
      quota = smaller(quota,
                      64 + smaller(used / 128, (state->limit - used) / 1024));
      if (!lane)
        state->levels += quota;
    }
    ticketRound<Policy>(grid, root, tree, state, lookup, pending, quota, 0, 0,
                        work, leaves);
    if (!lane) {
      ++state->batches;
      state->done = tree[0].solved() || state->stop ||
                    (tree[0].proof == infinity && tree[0].disproof == infinity);
    }
    grid.sync();
  } while (!state->done);
  if (leaves)
    atomicAdd(&state->tasks, (unsigned long long)leaves);
  if (work)
    atomicAdd(&state->expanded, (unsigned long long)work);
}
// One resident block per root move. Only the estimated cost of each
// branch crosses block boundaries. No tree node has two owners.
__global__ void branches(Board root, Node *tree, State *state,
                         const Tables *lookup, unsigned *pending,
                         unsigned width) {
  const unsigned lane = threadIdx.x, group = blockIdx.x, id = group + 1;
  const unsigned moves = tree[0].count;
  unsigned work = 0, leaves = 0, batches = 0, slots = 0;
  __shared__ unsigned quota;
  // The cooperative launch keeps every branch resident while its peers poll.
  if (group < moves && moves <= gridDim.x) {
    Board start = root.after(tree[id].move);
    using Score = cuda::atomic_ref<unsigned, cuda::thread_scope_device>;
    unsigned previous = 0;
    for (;;) {
      if (lane < 32) {
        unsigned best = infinity;
        for (unsigned j = lane; j < moves; j += 32)
          best = smaller(
              best, Score(state->sizes[j]).load(cuda::memory_order_relaxed));
        for (unsigned offset = 16; offset; offset /= 2)
          best = smaller(best, __shfl_down_sync(~0u, best, offset));
        if (!lane) {
          const Node &n = tree[id];
          const unsigned cost = n.solved() ? infinity : n.disproof;
          if (cost != previous) {
            Score(state->sizes[group]).store(cost, cuda::memory_order_relaxed);
            previous = cost;
          }
          if (!n.disproof)
            atomicExch(&state->stop, 1u);
          if (cost == infinity ||
              Score(state->stop).load(cuda::memory_order_relaxed))
            quota = ~0u;
          else
            quota = cost <= best              ? width
                    : cost <= best + best / 4 ? (width + 3) / 4
                                              : 0;
        }
      }
      __syncthreads();
      const unsigned allocated = quota;
      __syncthreads();
      if (allocated == ~0u)
        break;
      if (!allocated) {
#if __CUDA_ARCH__ >= 700
        __nanosleep(256);
#endif
        continue;
      }
      ++batches;
      slots += allocated;
      ticketRound(cooperative_groups::this_thread_block(), start, tree, state,
                  lookup, pending, allocated, id, 1, work, leaves);
    }
  }
  if (!lane) {
    atomicAdd(&state->batches, batches);
    atomicAdd(&state->levels, (unsigned long long)slots);
  }
  if (leaves)
    atomicAdd(&state->tasks, (unsigned long long)leaves);
  if (work)
    atomicAdd(&state->expanded, (unsigned long long)work);
}
__global__ void finishBranches(Node *tree) {
  if (tree[0].count && tree[0].count <= 64)
    propagate(tree, 0);
}
// Copy only the selected strategy. At a win take the first losing child,
// at a loss take every reply. Never hand a truncated proof to the checker.
__global__ void packStrategy(const Node *tree, Node *out, unsigned limit,
                             unsigned *size, unsigned stride = 0,
                             unsigned base = 0) {
  unsigned root = base + blockIdx.x * stride;
  if (stride && !tree[root].solved()) {
    if (!threadIdx.x)
      size[blockIdx.x] = 0;
    return;
  }
  out += size_t(blockIdx.x) * limit;
  size += blockIdx.x;
  __shared__ unsigned first, end, tail;
  if (!threadIdx.x) {
    out[0] = tree[root];
    first = 0;
    end = tail = 1;
  }
  __syncthreads();
  while (first < end && end <= limit) {
    for (unsigned i = first + threadIdx.x; i < end; i += blockDim.x) {
      Node n = out[i];
      if (!n.count)
        continue;
      unsigned begin = n.first, count = n.count;
      if (!n.proof) {
        while (begin < n.first + n.count && tree[begin].disproof)
          ++begin;
        count = begin == n.first + n.count ? 0 : 1;
      }
      unsigned slot = atomicAdd(&tail, count);
      if (slot + count > limit)
        continue;
      out[i].first = slot;
      out[i].count = count;
      for (unsigned j = 0; j < count; ++j)
        out[slot + j] = tree[begin + j];
    }
    __syncthreads();
    if (!threadIdx.x) {
      first = end;
      end = tail;
    }
    __syncthreads();
  }
  if (!threadIdx.x)
    *size = tail;
}
struct DeviceArena {
  static constexpr unsigned packLimit = 1u << 18;
  Node *packed = nullptr;
  unsigned *pending = nullptr;
  unsigned slots = 0;
  void resizePending(unsigned budget) {
    if (!packed)
      check(cudaMalloc(&packed, packLimit * sizeof(Node)));
    if (slots >= budget)
      return;
    check(cudaFree(pending));
    pending = nullptr;
    slots = 0;
    check(cudaMalloc(&pending, sizeof(unsigned) * budget));
    slots = budget;
  }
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
    cudaFree(packed);
    cudaFree(pending);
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
Result device_solve(Board root, unsigned budget, Backend mode, unsigned steps,
                    unsigned burst) {
  bool hybrid = mode == Backend::hybrid, graph = mode == Backend::graph;
  bool wave = mode == Backend::wave || graph || mode == Backend::burst;
  bool ticket = ticketMode(mode), async = mode == Backend::branches;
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
    if (ticket) {
      arena.resizePending(budget);
      void *ticketArgs[] = {&root,         &tree,          &state,
                            &arena.lookup, &arena.pending, &steps};
      unsigned threads = async ? ((steps + 31) / 32) * 32 : 128;
      unsigned blocks = async ? 64 : (steps + 127) / 128;
      auto kernel = async                       ? branches
                    : mode == Backend::offers   ? tickets<Backend::offers>
                    : mode == Backend::counter  ? tickets<Backend::counter>
                    : mode == Backend::bands    ? tickets<Backend::bands>
                    : mode == Backend::material ? tickets<Backend::material>
                    : mode == Backend::negamax  ? tickets<Backend::negamax>
                    : mode == Backend::adaptive ? tickets<Backend::adaptive>
                                                : tickets<Backend::tickets>;
      int resident = 0, device = 0, sm = 0;
      check(cudaGetDevice(&device));
      check(
          cudaDeviceGetAttribute(&sm, cudaDevAttrMultiProcessorCount, device));
      check(cudaOccupancyMaxActiveBlocksPerMultiprocessor(&resident, kernel,
                                                          threads, 0));
      if (blocks > unsigned(resident * sm))
        throw std::runtime_error("ticket width exceeds resident grid");
      check(cudaLaunchCooperativeKernel((void *)kernel, blocks, threads,
                                        ticketArgs));
      if (async) {
        finishBranches<<<1, 1>>>(tree);
        check(cudaGetLastError());
      }
    } else if (wave) {
      void *waveArgs[] = {&root,         &tree,        &state,
                          &arena.lookup, &arena.queue, &arena.history,
                          &steps,        &arena.graph, &burst};
      check(cudaLaunchCooperativeKernel(burst   ? (void *)wavefront<false, true>
                                        : graph ? (void *)wavefront<true>
                                                : (void *)wavefront<false>,
                                        std::min(16u, (steps + 255) / 256), 256,
                                        waveArgs));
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
  unsigned entries = host[0].solved() ? used : 1;
  if (ticket && host[0].solved() && used > 32768) {
    unsigned limit = std::min(used, DeviceArena::packLimit);
    packStrategy<<<1, 256>>>(tree, arena.packed, limit, arena.pending);
    check(cudaGetLastError());
    unsigned count;
    check(cudaMemcpy(&count, arena.pending, sizeof(count),
                     cudaMemcpyDeviceToHost));
    if (count <= limit) {
      tree = arena.packed;
      entries = count;
      check(
          cudaMemcpy(host.data(), tree, sizeof(Node), cudaMemcpyDeviceToHost));
    }
  }
  if (host[0].solved() && entries > 1) {
    if (host.size() < entries)
      host.resize(entries);
    check(cudaMemcpy(host.data() + 1, tree + 1, (entries - 1) * sizeof(Node),
                     cudaMemcpyDeviceToHost));
  }
  return {host.data(),
          size_t(summary.expanded),
          used,
          size_t(summary.hits),
          summary.batches,
          summary.levels,
          summary.tasks,
          entries};
}
} // namespace anti
