#pragma once
#include "../neural/oracle.hpp"
#include <cmath>
#include <cstdlib>
#include <utility>
#include <vector>

namespace guidance {
inline size_t ranked = 0;
inline size_t evaluated = 0;
// Use the same layer as the transposition table. When DFPN regenerates
// a pending move list it must produce exactly the same permutation.
inline void rank(const anti::Board &b, anti::MoveBuffer<anti::MaxMoves> &moves,
                 unsigned layer) {
  static const char *path = std::getenv("WDL_MODEL");
  static const bool rootOnly = std::getenv("WDL_ROOT_ONLY") != nullptr;
  if (!path || moves.count < 2 || layer > (rootOnly ? 0u : 1u) ||
      __builtin_popcountll(b.side[0] | b.side[1]) > 6)
    return;
  static const anti::Oracle model(path);
  std::vector<std::pair<float, anti::Move>> candidates;
  candidates.reserve(moves.count);
  for (int i = 0; i < moves.count; ++i) {
    auto m = moves.moves[i];
    auto child = b.after(m);
    if (!child.side[0] || !child.side[1] || child.ep >= 0) return;
    auto p = model.predict(child);
    ++evaluated;
    // Child probabilities are from the opponent's point of view.
    float score = p.loss - p.win;
    if (!std::isfinite(score)) throw std::runtime_error("non-finite WDL score");
    candidates.emplace_back(score,m);
  }
  ++ranked;
  std::stable_sort(candidates.begin(), candidates.end(),
                   [](auto &a, auto &b) { return a.first > b.first; });
  for (int i = 0; i < moves.count; ++i) moves.moves[i] = candidates[i].second;
}
}
