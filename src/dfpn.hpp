#pragma once
#include "tree.hpp"
#include <atomic>
#ifdef _OPENMP
#include <omp.h>
#endif
#include <algorithm>
#include <cstring>
#include <memory>
#include <vector>

namespace anti {
// Only closed subtrees can be shared. An entry points to immutable proof
// edges, so a cache hit cannot introduce a back edge to an active ancestor.
struct CacheEntry {
  Board board;
  unsigned id, generation;
};
struct Worker {
  std::unique_ptr<CacheEntry[]> cache;
  unsigned generation = 0;
  unsigned long long expanded = 0, hits = 0;
  static constexpr unsigned slots = 1 << 16;
  void reset() {
    if (!cache || ++generation == 0) {
      cache = std::make_unique<CacheEntry[]>(slots);
      generation = 1;
    }
    expanded = hits = 0;
  }
  CacheEntry &lookup(const Board &b) {
    Bits key = b.side[0] ^ (b.side[1] * 0x9e3779b97f4a7c15ULL);
    for (int k = 1; k <= 6; k++)
      key = (key ^ b.pieces[k]) * 0x517cc1b727220a95ULL;
    return cache[(key >> 48) ^ unsigned(b.turn)];
  }
};
struct Dfpn {
#ifdef LEAF_GUIDE
  // Optional finite priors only. A table lookup cannot mark a node solved.
  void (*guide)(const Board &, Node *, int) = nullptr;
#endif
  std::unique_ptr<Node[]> storage;
  std::vector<Worker> workers;
  unsigned capacity = 0, limit = 0;
  std::atomic<unsigned> used;
  std::atomic<bool> stopped;
  unsigned allocate(unsigned count) {
    unsigned first = used.fetch_add(count, std::memory_order_relaxed);
    if (first + count > limit) {
      stopped = true;
      return 0;
    }
    return first;
  }
  // Put offers first while preserving the relative order in each group.
  static void prioritize(const Board &b, MoveBuffer<MaxMoves> &list) {
    if (list.count < 2)
      return;
    Bits mask = offerTargets(b, tables);
    Move quiet[MaxMoves];
    int count = 0, deferred = 0;
    for (int i = 0; i < list.count; i++) {
      auto m = list.moves[i];
      if (mask & bit(m.to))
        list.moves[count++] = m;
      else
        quiet[deferred++] = m;
    }
    std::copy_n(quiet, deferred, list.moves + count);
  }
  template <bool Offers = false>
  void visit(Worker &w, unsigned id, const Board &b, unsigned phi,
             unsigned delta, int depth) {
    Node &n = storage[id];
    if (depth >= 256) {
      // A horizon leaf supplies neither a proof nor a disproof. Keep
      // searching siblings that can still establish a finite strategy.
      n.proof = n.disproof = infinity;
      return;
    }
    auto &entry = w.lookup(b);
    if (entry.generation == w.generation &&
        !std::memcmp(&entry.board, &b, sizeof(Board))) {
      auto move = n.move;
      n = storage[entry.id];
      n.move = move;
      w.hits++;
      return;
    }
    if (!n.count) {
      MoveBuffer<MaxMoves> r;
      expand(b, tables, r);
      w.expanded++;
      if (r.count <= 0) {
        terminal(n, r.count);
        return;
      }
      if (r.count > MaxMoves) {
        stopped = true;
        return;
      }
      auto start = allocate(r.count);
      if (!start)
        return;
      if constexpr (Offers)
        prioritize(b, r);
      n.first = start;
      n.count = r.count;
      n.disproof = r.count;
      for (int i = 0; i < r.count; i++)
        storage[start + i] = Node{.move = r.moves[i]};
#ifdef LEAF_GUIDE
      if (guide && depth < 4 && r.count > 1)
        guide(b, storage.get() + start, r.count);
#endif
    }
    while (n.proof < phi && n.disproof < delta && !n.solved() &&
           !stopped.load(std::memory_order_relaxed)) {
      unsigned best = infinity, second = infinity, index = n.first;
      for (unsigned i = n.first; i < n.first + n.count; i++) {
        unsigned d = storage[i].disproof;
        if (d < best) {
          second = best;
          best = d;
          index = i;
        } else
          second = smaller(second, d);
      }
      auto &child = storage[index];
      // Negamax DFPN: the child's proof replaces its contribution to the
      // parent sum. Its disproof competes with the next cheapest sibling.
      visit<Offers>(w, index, b.after(child.move),
                    delta - n.disproof + child.proof, smaller(phi, second + 1),
                    depth + 1);
      propagate(storage.get(), id);
    }
    // If every child has infinite disproof, selection has no remaining
    // candidate. A finite sum here would reschedule this node forever.
    if (n.proof == infinity && !n.solved())
      n.disproof = infinity;
    if (n.solved())
      entry = {b, id, w.generation};
  }
  template <bool Offers = false>
  void solve(Board root, unsigned budget, int threads) {
    if (capacity < budget) {
      storage = std::make_unique_for_overwrite<Node[]>(budget);
      capacity = budget;
    }
    limit = budget;
    used = 1;
    stopped = false;
    storage[0] = Node{};
    MoveBuffer<MaxMoves> r;
    expand(root, tables, r);
    auto &n = storage[0];
    if (r.count <= 0) {
      workers.clear();
      terminal(n, r.count);
      return;
    }
    if (r.count > MaxMoves || !allocate(r.count)) {
      workers.clear();
      return;
    }
    if constexpr (Offers)
      prioritize(root, r);
    n.first = 1;
    n.count = r.count;
    for (int i = 0; i < r.count; i++)
      storage[1 + i] = Node{.move = r.moves[i]};
#ifdef LEAF_GUIDE
    if (guide && r.count > 1)
      guide(root, storage.get() + 1, r.count);
#endif
#ifdef _OPENMP
    threads = std::min({threads, r.count, omp_get_max_threads()});
#else
    threads = 1;
#endif
    workers.resize(threads);
    for (auto &w : workers)
      w.reset();
    unsigned threshold = 2;
    while (!n.solved() && !stopped) {
#ifdef _OPENMP
#pragma omp parallel for schedule(dynamic, 1) num_threads(threads)
#endif
      for (int i = 1; i <= r.count; i++) {
        int worker = 0;
#ifdef _OPENMP
        worker = omp_get_thread_num();
#endif
        auto &child = storage[i];
        if (!child.solved() && child.disproof < threshold)
          visit<Offers>(workers[worker], i, root.after(child.move), infinity,
                        threshold, 1);
      }
      propagate(storage.get(), 0);
      threshold = smaller(infinity, n.proof + n.proof / 4 + 1);
      if (n.proof == infinity && !n.solved())
        break;
    }
  }
};
} // namespace anti
