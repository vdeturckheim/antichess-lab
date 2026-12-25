// Necessary conditions for stalemate versus one bishop. Each immobile
// nonpawn needs a friendly blocker at every adjacent destination, and
// a pawn needs a blocker just ahead. A lone opposing bishop can block
// at most one such square. Search only connected forced blockers.
#include "../../src/fen.hpp"
#include <bit>
#include <iostream>
using namespace anti;
using Mask = uint64_t;
Mask bitAt(int s) { return 1ull << s; }
int shade(int s) { return (s ^ (s >> 3)) & 1; }
Mask need[7][64];
uint64_t tries = 0;
Position start;
bool possible(Position p, Mask missing, Mask occupied, Mask avail, int black,
              int complex) {
  ++tries;
  missing &= ~occupied;
  if (!missing) {
    for (int i = 0; i < 64; ++i)
      std::cerr << " PNBRQK  pnbrqk"[p.squares[i]];
    std::cerr << "\n";
    return true;
  }
  if (std::popcount(missing) > std::popcount(avail))
    return false;
  int s = std::countr_zero(missing);
  for (Mask left = avail; left; left &= left - 1) {
    int k = std::countr_zero(left);
    int pc = start.squares[k];
    for (int t = pc; t <= (pc == Pawn ? King : pc); ++t) {
      if (t == Pawn && (s % 8 != k % 8 || s < k || s >= 56))
        continue;
      if (t == Bishop && pc == Bishop && shade(s) != shade(k))
        continue;
      p.squares[s] = t;
      Mask extra = need[t][s];
      if (black >= 0 && (extra & bitAt(black)))
        continue;
      if (possible(p, missing | extra, occupied | bitAt(s), avail ^ bitAt(k),
                   black, complex))
        return true;
      if (t == Pawn && black < 0 && shade(s + 8) == complex &&
          !(extra & (missing | occupied))) {
        p.squares[s + 8] = 8 | Bishop;
        if (possible(p, missing, occupied | bitAt(s), avail ^ bitAt(k), s + 8,
                     complex))
          return true;
        p.squares[s + 8] = 0;
      }
    }
  }
  return false;
}
int main(int argc, char **argv) {
  if (argc != 2)
    return 1;
  start = parse(argv[1]);
  Mask men = 0;
  int complex = -1;
  for (int s = 0; s < 64; s++) {
    int pc = start.squares[s];
    if (!pc)
      continue;
    if (color(pc)) {
      if (complex != -1 || kind(pc) != Bishop)
        return 1;
      complex = shade(s);
    } else
      men |= bitAt(s);
  }
  if (complex < 0)
    return 1;
  for (int s = 0; s < 64; s++) {
    if (s < 56)
      need[Pawn][s] = bitAt(s + 8);
    for (int t = Knight; t <= King; ++t) {
      Position p{};
      p.squares[s] = t;
      auto l = legal(p);
      for (int j = 0; j < l.count; ++j) {
        int r = l.items[j].to;
        if (t == Knight ||
            std::max(abs(s % 8 - r % 8), abs(s / 8 - r / 8)) == 1)
          need[t][s] |= bitAt(r);
      }
    }
  }
  for (int k = 0; k < 64; ++k)
    if (start.squares[k] == Bishop && shade(k) != complex) {
      for (int s = 0; s < 64; ++s)
        if (shade(s) != complex) {
          Position p{};
          p.squares[s] = Bishop;
          if (possible(p, need[Bishop][s], bitAt(s), men ^ bitAt(k), -1,
                       complex)) {
            std::cout << "inconclusive " << tries << "\n";
            return 2;
          }
        }
      std::cout << "white cannot win " << tries << "\n";
      return 0;
    }
  return 2;
}
