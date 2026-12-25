// Remove repeated placements in a *finite extracted tree*. No circular
// reference can count as a solved node. We may only copy the children of
// a proper descendant with the same position and outcome to its ancestor.
// Each rewrite strictly decreases the reachable expanded tree size.
struct Shortcut {
  std::vector<Node> &nodes;
  struct Frame {
    U id;
    Position position;
  };
  std::vector<Frame> path;
  size_t removed = 0;
  static bool compatible(const Position &a, const Position &b) {
    if (a.side != b.side || std::memcmp(a.squares, b.squares, 64))
      return false;
    if (a.ep == b.ep)
      return true;
    // An expired en-passant right is immaterial only when both complete
    // legal move lists still agree. Conservative on ordering differences.
    auto x = legal(a), y = legal(b);
    if (x.count != y.count)
      return false;
    for (int j = 0; j < x.count; j++)
      if (!same(x.items[j], y.items[j]))
        return false;
    return true;
  }
  // Return the index that must restart, or -1 for a normal return.
  int walk(U id, Position p) {
    auto &n = nodes.at(id);
    if (!n.count)
      return -1;
    for (auto &a : path) {
      if (!compatible(a.position, p))
        continue;
      Node &ancestor = nodes.at(a.id);
      if (ancestor.proof != n.proof || ancestor.disproof != n.disproof)
        throw std::logic_error("inconsistent cycle");
      ancestor.first = n.first;
      ancestor.count = n.count;
      ++removed;
      return int(a.id);
    }
    path.push_back({id, p});
    for (U j = 0; j < n.count;) {
      U child = n.first + j;
      int restart = walk(child, play(p, nodes.at(child).move));
      if (restart == int(id))
        j = 0;
      else if (restart >= 0) {
        path.pop_back();
        return restart;
      } else
        ++j;
    }
    path.pop_back();
    return -1;
  }
};
