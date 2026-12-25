// Enumerate the entire two-ply antichess opening population.
#include "../src/antichess.hpp"
#include <iostream>
#include <string>
using namespace anti;
std::string square(int s) { return {char('a' + s % 8), char('1' + s / 8)}; }
std::string fen(const Position &p, int clock) {
  std::string out;
  for (int y = 7; y >= 0; --y) {
    int empty = 0;
    for (int x = 0; x < 8; ++x) {
      auto piece = p.squares[y * 8 + x];
      if (!piece) {
        ++empty;
        continue;
      }
      if (empty)
        out += char('0' + empty);
      empty = 0;
      out += " PNBRQK  pnbrqk"[piece];
    }
    if (empty)
      out += char('0' + empty);
    if (y)
      out += '/';
  }
  return out + " w - " + (p.ep < 0 ? "-" : square(p.ep)) + " " +
         std::to_string(clock) + " 2";
}
int main() {
  Position start{};
  int back[] = {Rook, Knight, Bishop, Queen, King, Bishop, Knight, Rook};
  for (int i = 0; i < 8; ++i) {
    start.squares[i] = back[i];
    start.squares[8 + i] = Pawn;
    start.squares[48 + i] = Pawn | 8;
    start.squares[56 + i] = back[i] | 8;
  }
  auto white = legal(start);
  int count = 0;
  for (int i = 0; i < white.count; ++i) {
    Move a = white.items[i];
    auto p = play(start, a);
    auto black = legal(p);
    for (int j = 0; j < black.count; ++j) {
      Move b = black.items[j];
      int clock = p.squares[b.from] != (Pawn | 8)
                      ? 1 + (start.squares[a.from] == Knight)
                      : 0;
      std::cout << square(a.from) << square(a.to) << square(b.from)
                << square(b.to) << "\t" << fen(play(p, b), clock) << "\n";
      ++count;
    }
  }
  return count != 400;
}
