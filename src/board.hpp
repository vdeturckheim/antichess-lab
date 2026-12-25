#pragma once
#include "antichess.hpp"
namespace anti {
using Bits = unsigned long long;
HD inline Bits bit(int s) { return 1ULL << s; }
HD inline int low(Bits b) {
#ifdef __CUDA_ARCH__
  return __ffsll(b) - 1;
#else
  return __builtin_ctzll(b);
#endif
}
struct Tables {
  Bits attacks[8][64]{}, ray[8][64]{};
  Tables() {
    int dx[] = {1, 1, 0, -1, -1, -1, 0, 1}, dy[] = {0, 1, 1, 1, 0, -1, -1, -1};
    for (int s = 0; s < 64; s++) {
      for (int t = 0; t < 64; t++) {
        int x = t % 8 - s % 8, y = t / 8 - s / 8;
        if (x * x + y * y == 5)
          attacks[Knight][s] |= bit(t);
        if (t != s && x * x + y * y <= 2)
          attacks[King][s] |= bit(t);
        if (x * x == 1 && y * y == 1)
          attacks[y < 0][s] |= bit(t);
      }
      for (int d = 0; d < 8; d++)
        for (int x = s % 8 + dx[d], y = s / 8 + dy[d]; inside(x, y);
             x += dx[d], y += dy[d])
          ray[d][s] |= bit(y * 8 + x);
    }
  }
};
inline const Tables tables;
struct Board {
  Bits side[2]{}, pieces[7]{};
  int turn, ep;
  explicit Board(const Position &p) : turn(p.side), ep(p.ep) {
    for (int i = 0; i < 64; i++)
      if (auto pc = p.squares[i]) {
        side[color(pc)] |= bit(i);
        pieces[kind(pc)] |= bit(i);
      }
  }
  Board() = default;
  HD Board after(Move m) const {
    Board b = *this;
    Bits from = bit(m.from), to = bit(m.to), removed = to;
    bool pawn = pieces[Pawn] & from;
    if (pawn && m.to == ep)
      removed |= bit(ep + (turn ? 8 : -8));
    b.ep =
        pawn && (int(m.from) - int(m.to) == 16 || int(m.to) - int(m.from) == 16)
            ? (m.from + m.to) / 2
            : -1;
    b.side[turn] ^= from | to;
    b.side[1 - turn] &= ~removed;
    for (int k = 1; k <= 6; k++) {
      b.pieces[k] &= ~(removed | from);
      if (m.promotion ? m.promotion == k : bool(pieces[k] & from))
        b.pieces[k] |= to;
    }
    b.turn ^= 1;
    return b;
  }
};
template <int Capacity> struct MoveBuffer {
  Move moves[Capacity];
  Move forced[12];
  int length;
  int count;
  // A long list is regenerated on the host with the full capacity.
  HD void add(int s, int t, int promo) {
    if (count < Capacity)
      moves[count] = {uint8_t(s), uint8_t(t), uint8_t(promo)};
    count++;
  }
};
using Expansion = MoveBuffer<64>;
template <int Capacity>
HD inline void expand(const Board &b, const Tables &tab,
                      MoveBuffer<Capacity> &out) {
  Bits own = b.side[b.turn], enemy = b.side[1 - b.turn], occupied = own | enemy;
  out.count = 0;
  if (!enemy) {
    out.count = -1;
    return;
  }
  bool capturing = false;
  for (int k = 1; k <= 6; k++) {
    for (Bits pieces = b.pieces[k] & own; pieces; pieces &= pieces - 1) {
      int s = low(pieces);
      Bits targets = 0;
      if (k == Pawn) {
        int step = b.turn ? -8 : 8;
        targets =
            tab.attacks[b.turn][s] & (enemy | (b.ep >= 0 ? bit(b.ep) : 0));
        if (!targets && !capturing && unsigned(s + step) < 64 &&
            !(occupied & bit(s + step))) {
          targets = bit(s + step);
          if (s / 8 == (b.turn ? 6 : 1) && !(occupied & bit(s + 2 * step)))
            targets |= bit(s + 2 * step);
        }
      } else if (k == King || k == Knight)
        targets = tab.attacks[k][s];
      else {
        for (int d = k == Bishop; d < 8; d += k == Queen ? 1 : 2) {
          Bits ray = tab.ray[d][s], blockers = ray & occupied;
          if (blockers) {
            int first;
            if (d < 4)
              first = low(blockers);
            else {
#ifdef __CUDA_ARCH__
              first = 63 - __clzll(blockers);
#else
              first = 63 - __builtin_clzll(blockers);
#endif
            }
            ray ^= tab.ray[d][first];
          }
          targets |= ray;
        }
      }
      if (!capturing && ((targets & enemy) ||
                         (k == Pawn && b.ep >= 0 && (targets & bit(b.ep))))) {
        capturing = true;
        out.count = 0;
      }
      targets &= capturing
                     ? (enemy | ((k == Pawn && b.ep >= 0) ? bit(b.ep) : 0))
                     : ~own;
      for (; targets; targets &= targets - 1) {
        int t = low(targets);
        if (k == Pawn && (t < 8 || t >= 56))
          for (int p = Knight; p <= King; p++)
            out.add(s, t, p);
        else
          out.add(s, t, 0);
      }
    }
  }
}
HD inline void frontier(Board board, const Tables &lookup, Expansion &out,
                        bool follow) {
  out.length = 0;
  for (;;) {
    expand(board, lookup, out);
    if (!follow || out.count != 1 || out.length == 12)
      return;
    Move move = out.moves[0];
    out.forced[out.length++] = move;
    board = board.after(move);
  }
}
// Approximate capture offers on the current board, for ordering only.
HD inline Bits offerTargets(const Board &b, const Tables &tab) {
  Bits occupied = b.side[0] | b.side[1], opp = b.side[1 - b.turn];
  Bits pawns = opp & b.pieces[Pawn];
  Bits targets = b.turn ? ((pawns & 0xfefefefefefefefeULL) << 7) |
                              ((pawns & 0x7f7f7f7f7f7f7f7fULL) << 9)
                        : ((pawns & 0xfefefefefefefefeULL) >> 9) |
                              ((pawns & 0x7f7f7f7f7f7f7f7fULL) >> 7);
  for (Bits x = opp & b.pieces[Knight]; x; x &= x - 1)
    targets |= tab.attacks[Knight][low(x)];
  for (Bits x = opp & b.pieces[King]; x; x &= x - 1)
    targets |= tab.attacks[King][low(x)];
  for (int d = 0; d < 8; ++d) {
    Bits sliders = opp & (b.pieces[Queen] | b.pieces[d % 2 ? Bishop : Rook]);
    for (; sliders; sliders &= sliders - 1) {
      Bits ray = tab.ray[d][low(sliders)], blockers = ray & occupied;
      if (blockers) {
#ifdef __CUDA_ARCH__
        int last = 63 - __clzll(blockers);
#else
        int last = 63 - __builtin_clzll(blockers);
#endif
        ray ^= tab.ray[d][d < 4 ? low(blockers) : last];
      }
      targets |= ray;
    }
  }
  return targets;
}
} // namespace anti
