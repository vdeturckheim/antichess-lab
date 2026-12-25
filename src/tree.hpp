#pragma once
#include "board.hpp"
namespace anti {
constexpr unsigned infinity = 1000000000;
struct Node {
  unsigned first = 0, proof = 1, disproof = 1;
  Move move{};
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
struct Result {
  const Node *tree;
  size_t expanded, stored, hits;
  unsigned batches = 0;
  unsigned long long levels = 0, tasks = 0;
  size_t entries = 0;
};
#ifdef ENABLE_CUDA
Result device_solve(Board root, unsigned budget, bool hybrid, bool wave,
                    unsigned steps, bool graph = false, unsigned burst = 0,
                    bool ticket = false);
#endif
} // namespace anti
