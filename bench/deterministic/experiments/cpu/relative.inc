// Priors for unexpanded edges only. Keep the same positive cost for
  // each implicit sibling, so revisits do not need per-edge storage.
  int profile = std::getenv("DISCOUNT") ? std::stoi(std::getenv("DISCOUNT")) : 0;
  // Widen the second-best threshold only on genuinely contested
  // choices. A single very cheap continuation needs no extra slack.
  U allowance(U second, U best, bool targetTurn) const {
    if (second >= infinity || second > best + best/2 || !best) return 0;
    switch (profile) {
      case 11: case 13: return targetTurn ? second/2 : 0;
      case 12: case 14: return targetTurn ? 0 : second/2;
      case 15: case 16: return targetTurn ? second : second/8;
      default: return 0;
    }
  }
  U prior(const Board& b, U side) const {
    int own = __builtin_popcountll(b.side[side]);
    int opp = __builtin_popcountll(b.side[side ^ 1]);
    int adjustment = 0;
    switch (profile) {
      case 1: adjustment = 2*(own-opp); break;
      case 2: adjustment = 5*(own-opp); break;
      case 13: case 14: case 16:
      case 3: adjustment = -3*opp + 24; break;
      case 4: adjustment = 3 * (2*__builtin_popcountll(b.side[side] & b.pieces[Pawn])-own); break;
      case 5: adjustment = -3 * (2*__builtin_popcountll(b.side[side] & b.pieces[Pawn])-own); break;
      case 6: adjustment = side == target ? 3*(own-opp) : 0; break;
      case 7: adjustment = side != target ? 3*(own-opp) : 0; break;
      case 8: adjustment = 6; break;
      case 9: adjustment = 2*own; break;
      case 10: adjustment = 2*(own-opp) + 5; break;
    }
    return 1u << std::clamp((own * int(scale) + adjustment)/16,0,10);
  }
