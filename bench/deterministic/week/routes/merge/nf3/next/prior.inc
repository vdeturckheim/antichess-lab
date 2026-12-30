  // Only search uses this filter. The verifier independently follows the
  // original move history and still decides whether a stream is acceptable.
  std::vector<Board> prefix;

  void remember(const std::vector<Position>& path, const Board& root) {
    prefix.clear();
    const int count = __builtin_popcountll(root.side[0] | root.side[1]);
    for (auto it = path.rbegin(); it != path.rend(); ++it) {
      const Board old(*it);
      // A capture reduces material. A noncapturing pawn step or promotion
      // permanently changes the pawn mask in this constant-material suffix.
      if (__builtin_popcountll(old.side[0] | old.side[1]) != count ||
          old.pieces[Pawn] != root.pieces[Pawn]) break;
      prefix.push_back(old);
    }
  }

  bool earlier(const Board& b) const {
    if (prefix.empty() || b.pieces[Pawn] != prefix.front().pieces[Pawn])
      return false;
    for (const auto& old : prefix) {
      // Compare the literal en passant target, even on an uncapturable
      // double step. The quiet clock is intentionally absent.
      if (old.turn == b.turn && old.ep == b.ep &&
          old.side[0] == b.side[0] && old.side[1] == b.side[1] &&
          std::memcmp(old.pieces, b.pieces, sizeof b.pieces) == 0)
        return true;
    }
    return false;
  }
