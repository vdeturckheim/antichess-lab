// Exhaust single-reply plans until we find a win or rule them out.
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
  bool first_win = false;
  void walk(const Position &p, const std::string &line) {
    // Four characters per ply in the internal line, promotion is one move.
    if (++nodes > 1000000 || line.size() >= 320)
      throw std::runtime_error("incomplete traversal");
    if (line.size() > best.size()) best = line;
    auto ours = checked(p);
    if (!ours.count) {
      ++wins;
      if (first_win) best = line;
      return;
    }
    for (int i = 0; i < ours.count; ++i) {
      auto m = ours.items[i];
      auto q = play(p, m);
      bool enemy_present = false;
      for (auto pc : q.squares)
        if (pc && color(pc) != p.side) enemy_present = true;
      if (!enemy_present) continue;
      auto replies = checked(q);
      if (replies.count != 1) continue;
      auto r = replies.items[0];
      if (!q.squares[r.to] && !(kind(q.squares[r.from]) == Pawn && r.to == q.ep))
        ++quiet;
      if (m.promotion || r.promotion) throw std::runtime_error("promotion encoding needed");
      walk(play(q, r), line + std::string{char('a'+m.from%8), char('1'+m.from/8),
                                         char('a'+m.to%8), char('1'+m.to/8),
                                         char('a'+r.from%8), char('1'+r.from/8),
                                         char('a'+r.to%8), char('1'+r.to/8)});
      if (first_win && wins) return;
    }
  }
};
int main(int argc, char **) {
  auto root = parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1");
  auto moves = checked(root);
  if (moves.count != 20) return 1;
  if (argc > 1) {
    std::cout << "start,prefixes_checked,found,quiet,winning_or_longest_line\n";
    for(int i=0;i<moves.count;i++) {
      auto m=moves.items[i];
      auto p=play(root,m);
      auto answers=checked(p);
      if(answers.count!=20) return 1;
      for(int j=0;j<answers.count;j++) {
        auto r=answers.items[j];
        Census c; c.first_win=true;
        c.walk(play(p,r),"");
        for(auto v:{m,r}) std::cout << char(97+v.from%8) << 1+v.from/8 << char(97+v.to%8) << 1+v.to/8;
        std::cout << "," << c.nodes << "," << c.wins << "," << c.quiet << "," << c.best << "\n";
      }
    }
    return 0;
  }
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
