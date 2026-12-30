// An optional search restriction on one side only. Never remove compulsory
// captures, including a capture onto an empty en passant square.
    if (list.count > 0 && U(b.turn) == target &&
        __builtin_popcountll(b.side[0] | b.side[1]) <= 6) {
      static unsigned mode = [] {
        const char *p = std::getenv("SLOW_PAWNS");
        if (!p) return 0u;
        if (*p < '0' || *p > '7' || p[1]) throw std::runtime_error("expected SLOW_PAWNS=0..7");
        return unsigned(*p - '0');
      }();
      const auto first = list.moves[0];
      const bool capture = (b.side[target ^ 1] & bit(first.to)) ||
          (first.to == b.ep && (b.pieces[Pawn] & bit(first.from)));
      if (mode && !capture) {
        int kept = 0;
        for (int j = 0; j < list.count; ++j) {
          Move m = list.moves[j];
          if ((mode & 1) && (b.pieces[Pawn] & bit(m.from))) continue;
          if ((mode & 2) && m.promotion) continue;
          if ((mode & 4) && wdl_filter::skip(b.after(m), target)) continue;
          list.moves[kept++] = m;
        }
        if (!kept) {
          // A failed restricted search cannot disprove an unrestricted win.
          n.move |= 0x8000;
          n.pn = infinity;
          n.dn = 0;
          ++exclusions;
          return;
        }
        list.count = kept;
      }
    }
