#define CERT_LIBRARY
#include "../../bench/hard-search/check-dag.cpp"
#include "../rc1/path.hpp"

int main() try {
  Path p{parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1")};
  p.follow("c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5a2 a1a2 f8c5 "
           "c2h7 c5f2 h7g7 f2e1 g7h8 e1d2 h8g8 d2c1 g8e8 c1b2 a2b2 a7a5 "
           "e8e6 f7e6 e2e4 a5a4");
  auto moves = legal(p.pos);
  check(moves.count == 20 && !p.pos.side && p.clock == 0, "root");
  std::cout << "white,black,tree,states,choices,plies,quiet\n";
  for (int i = 0; i < moves.count; ++i) {
    auto u = code(moves.items[i]);
    Path q = p;
    q.advance(u);
    std::ifstream in(u + ".dag");
    if (!in) {
      std::cout << u << ",,,,,,\n";
      continue;
    }
    Replay r{in};
    auto s = r.verify(q.pos, q.clock);
    std::cout << u << ',' << code(s.choice) << ',' << s.size << ','
              << r.states.size() << ',' << r.choices << ',' << s.height
              << ',' << r.maxQuiet << '\n';
  }
} catch (const std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
