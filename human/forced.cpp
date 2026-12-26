// Exhaust all Black plans that leave White exactly one move every turn.
#include "../src/fen.hpp"
#include <algorithm>
#include <iostream>
#include <string>
using namespace anti;
#include "../src/board.hpp"
Moves checked(const Position &p) {
  auto ref = legal(p);
  MoveBuffer<MaxMoves> fast;
  expand(Board(p), tables, fast);
  if (ref.count != fast.count) throw std::runtime_error("count mismatch");
  auto code = [](Move m) { return m.from + 64 * m.to + 4096 * m.promotion; };
  auto less = [&](Move a, Move b) { return code(a) < code(b); };
  std::sort(ref.items, ref.items + ref.count, less);
  std::sort(fast.moves, fast.moves + fast.count, less);
  for (int i=0; i<ref.count; ++i)
    if (code(ref.items[i]) != code(fast.moves[i]))
      throw std::runtime_error("move mismatch");
  return ref;
}
struct Census {
  size_t nodes = 0, wins = 0, quiet = 0;
  std::string best;
  void walk(const Position &p, const std::string &line) {
    // Four characters per ply in the internal line, promotion is one move.
    if (++nodes > 1000000 || line.size() >= 320)
      throw std::runtime_error("incomplete traversal");
    if (line.size() > best.size()) best = line;
    auto black = checked(p);
    if (!black.count) {
      ++wins;
      return;
    }
    for (int i = 0; i < black.count; ++i) {
      auto m = black.items[i];
      auto q = play(p, m);
      bool white_present = false;
      for (auto pc : q.squares)
        if (pc && !color(pc)) white_present = true;
      if (!white_present) continue;
      auto white = checked(q);
      if (white.count != 1) continue;
      auto r = white.items[0];
      if (!q.squares[r.to] && !(kind(q.squares[r.from]) == Pawn && r.to == q.ep))
        ++quiet;
      walk(play(q, r), line + std::string{char('a'+m.from%8), char('1'+m.from/8),
                                         char('a'+m.to%8), char('1'+m.to/8),
                                         char('a'+r.from%8), char('1'+r.from/8),
                                         char('a'+r.to%8), char('1'+r.to/8)});
    }
  }
};
int main() {
  auto root = parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1");
  auto moves = checked(root);
  if (moves.count != 20) return 1;
  std::cout << "first,prefixes,max_forced_white_moves,wins,quiet,example\n";
  for (int i = 0; i < moves.count; ++i) {
    auto m = moves.items[i];
    Census c;
    c.walk(play(root, m), "");
    std::cout << char('a'+m.from%8) << 1+m.from/8 << char('a'+m.to%8) << 1+m.to/8
              << ',' << c.nodes << ',' << c.best.size()/8 << ',' << c.wins
              << ',' << c.quiet << ',' << c.best << '\n';
  }
}
