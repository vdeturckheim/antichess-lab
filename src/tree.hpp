#pragma once
#include "board.hpp"
#include <string_view>
namespace anti {
constexpr unsigned infinity = 1000000000;
struct Node {
  unsigned first = 0, proof = 1, disproof = 1;
  Move move{};
  unsigned char offer = 0;
  unsigned short count = 0;
  HD bool solved() const { return !proof || !disproof; }
};
HD inline unsigned smaller(unsigned a, unsigned b) { return a < b ? a : b; }
HD inline void propagate(Node *tree, unsigned id) {
  auto &n = tree[id];
  unsigned proof = infinity, disproof = 0;
  for (unsigned i = n.first; i < n.first + n.count; i++) {
    proof = smaller(proof, tree[i].disproof);
    disproof = smaller(infinity, disproof + tree[i].proof);
  }
  n.proof = proof;
  n.disproof = disproof;
}
HD inline void terminal(Node &n, int count) {
  n.proof = count < 0 ? infinity : 0;
  n.disproof = count < 0 ? 0 : infinity;
}
// Remaining pieces estimate the cost of a finite shedding strategy.
// Only unknown leaves receive these strictly positive priors.
HD inline unsigned shedCost(Bits pieces, unsigned scale) {
#ifdef __CUDA_ARCH__
  unsigned count = __popcll(pieces);
#else
  unsigned count = __builtin_popcountll(pieces);
#endif
  return 1u << smaller(10u, count * scale / 16);
}
struct Result {
  const Node *tree;
  size_t expanded, stored, hits;
  unsigned batches = 0;
  unsigned long long levels = 0, tasks = 0;
  size_t entries = 0;
};
enum class Backend {
  host,
  native,
  hybrid,
  wave,
  graph,
  burst,
  tickets,
  branches,
  offers,
  counter,
  negamax,
  adaptive,
  material,
  bands
};
inline Backend backend(std::string_view name) {
#ifdef ENABLE_CUDA
  constexpr struct {
    std::string_view name;
    Backend value;
  } gpu[] = {{"native", Backend::native},     {"hybrid", Backend::hybrid},
             {"wave", Backend::wave},         {"graph", Backend::graph},
             {"burst", Backend::burst},       {"tickets", Backend::tickets},
             {"branches", Backend::branches}, {"offers", Backend::offers},
             {"counter", Backend::counter},   {"negamax", Backend::negamax},
             {"adaptive", Backend::adaptive}, {"material", Backend::material},
             {"bands", Backend::bands}};
  for (auto entry : gpu)
    if (entry.name == name)
      return entry.value;
#else
  (void)name;
#endif
  return Backend::host;
}
constexpr bool ticketMode(Backend b) {
  return b == Backend::tickets || b == Backend::branches ||
         b == Backend::offers || b == Backend::counter ||
         b == Backend::negamax || b == Backend::adaptive ||
         b == Backend::material || b == Backend::bands;
}
#ifdef ENABLE_CUDA
Result device_solve(Board root, unsigned budget, Backend mode, unsigned steps,
                    unsigned burst);
#endif
} // namespace anti
