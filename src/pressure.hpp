#pragma once
#include "dfpn.hpp"
#include <type_traits>
namespace anti {
// A worker owns a tree, a solved-position table and a frontier cost model.
// Positive priors disappear on expansion. Only terminals and complete
// negamax propagation can introduce a zero proof or disproof.
struct Pressure {
  // Reserve the address range without touching every node before search.
  // Construct each trivial node once per allocation in the active prefix.
  struct Release {
    size_t capacity = 0;
    void operator()(Node *data) const noexcept {
      std::allocator<Node>{}.deallocate(data, capacity);
    }
  };
  static_assert(std::is_trivially_destructible_v<Node>);
  std::unique_ptr<Node[], Release> storage{nullptr, Release{}};
  Worker worker;
  unsigned capacity = 0, used = 0, limit = 0, scale = 1, slack = 0;
  // 0/1/2 penalize quiet choices for both/root/opponent respectively.
  // 3 weights each side by its own count, 4 uses the mean, 5 swaps
  // the counts, 6 weights only the root player's shedding cost.
  unsigned side = 0, policy = 0;
  bool stopped = false;
  const std::atomic<int> *winner = nullptr;

  void visit(unsigned id, const Board &b, unsigned phi, unsigned delta,
             unsigned depth) {
    if (winner && !(worker.expanded & 63) &&
        winner->load(std::memory_order_relaxed) >= 0) {
      stopped = true;
      return;
    }
    Node &n = storage[id];
    if (depth >= 256) {
      n.proof = n.disproof = infinity;
      return;
    }
    auto &entry = worker.lookup(b);
    if (entry.generation == worker.generation &&
        !std::memcmp(&entry.board, &b, sizeof(Board))) {
      auto move = n.move;
      n = storage[entry.id];
      n.move = move;
      ++worker.hits;
      return;
    }
    if (!n.count) {
      Expansion list;
      expand(b, tables, list);
      ++worker.expanded;
      if (list.count <= 0) {
        terminal(n, list.count);
        return;
      }
      if (used + list.count > limit) {
        stopped = true;
        return;
      }
      if (list.count > 64) {
        MoveBuffer<MaxMoves> wide;
        expand(b, tables, wide);
        if (wide.count > MaxMoves) {
          stopped = true;
          return;
        }
        init(n, b, wide.moves, wide.count);
      } else
        init(n, b, list.moves, list.count);
    }
    while (!stopped && !n.solved() && n.proof < phi && n.disproof < delta) {
      unsigned best = infinity, second = infinity, index = n.first;
      for (unsigned i = n.first; i < n.first + n.count; ++i) {
        unsigned d = storage[i].disproof;
        if (d < best) {
          second = best;
          best = d;
          index = i;
        } else
          second = smaller(second, d);
      }
      auto &child = storage[index];
      unsigned next = smaller(phi, second + 1 + (slack ? second / slack : 0));
      // The loop guard guarantees an unsaturated parent sum. All other
      // siblings retain their values, including the second-best cost.
      unsigned rest = n.disproof - child.proof;
      visit(index, b.after(child.move), delta - rest, next, depth + 1);
      n.proof = smaller(second, child.disproof);
      n.disproof = smaller(infinity, rest + child.proof);
    }
    if (n.proof == infinity && !n.solved())
      n.disproof = infinity;
    if (n.solved())
      entry = {b, id, worker.generation};
  }
  void init(Node &n, const Board &b, const Move *moves, int count) {
    n.first = used;
    n.count = count;
    n.disproof = count;
    n.proof = infinity;
    if (policy >= 3) {
      unsigned us = __builtin_popcountll(b.side[b.turn]),
               them = __builtin_popcountll(b.side[1 - b.turn]);
      unsigned avg = (us + them) / 2;
      auto weight = [&](unsigned pieces) {
        return 1u << std::min(10u, (pieces * scale) / 16);
      };
      unsigned a = policy == 3 ? shedCost(b.side[b.turn], scale)
                               : weight(policy == 4 ? avg : them);
      unsigned d = policy == 3 ? shedCost(b.side[1 - b.turn], scale)
                               : weight(policy == 4 ? avg : us);
      if (policy == 6) {
        a = b.turn == side ? weight(us) : 1;
        d = b.turn == side ? 1 : weight(them);
      }
      n.proof = a;
      n.disproof = d * count;
      for (int j = 0; j < count; ++j)
        std::construct_at(storage.get() + used++,
                          Node{.proof = d, .disproof = a, .move = moves[j]});
      return;
    }
    unsigned penalty = scale;
    if ((policy == 1 && b.turn != side) || (policy == 2 && b.turn == side))
      penalty = 1;
    Bits mask = count > 1 && penalty > 1 ? offerTargets(b, tables) : ~Bits(0);
    for (int j = 0; j < count; ++j) {
      Node child{};
      child.move = moves[j];
      child.disproof = mask & bit(moves[j].to) ? 1 : penalty;
      std::construct_at(storage.get() + used++, child);
      n.proof = smaller(n.proof, child.disproof);
    }
  }
  void solve(Board b, unsigned budget, unsigned cost, unsigned divisor,
             unsigned type = 0) {
    side = b.turn;
    policy = type;
    if (capacity < budget) {
      storage = decltype(storage)(std::allocator<Node>{}.allocate(budget),
                                  Release{budget});
      capacity = budget;
    }
    used = 1;
    limit = budget;
    scale = cost;
    slack = divisor;
    stopped = false;
    worker.reset();
    std::construct_at(storage.get());
    visit(0, b, infinity, infinity, 0);
  }
};
} // namespace anti
