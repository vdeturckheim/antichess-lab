// A parent has no mutable children between the last countdown and the
// next block barrier. Store the minimum and tie count in Node's padding
// to avoid re-scanning the same sibling list on every visiting lane.
// Called only for private (no shared TT) trees in this experiment.
template <Backend P>
__device__ __forceinline__ void summarize(Node *tree, unsigned id, unsigned ply) {
  auto &n = tree[id];
  unsigned proof = infinity, disproof = 0;
  constexpr unsigned cap = hinted(P) ? 2 * infinity : infinity;
  unsigned best = cap, first = 0, ties = 0;
  for (unsigned i = n.first; i < n.first + n.count; ++i) {
    const auto &child = tree[i];
    proof = smaller(proof, child.disproof);
    disproof = smaller(infinity, disproof + child.proof);
    unsigned cost = child.solved() ? cap : priority<P>(child, ply);
    if (cost < best) {
      first = i - n.first + 1;
      ties = 0;
      best = cost;
    }
    ties += cost == best;
  }
  n.proof = proof;
  n.disproof = disproof;
  n.winner = best == cap || n.count > 255 ? 0 : (ties << 8) | first;
}
