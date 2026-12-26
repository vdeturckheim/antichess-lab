#define CERT_LIBRARY
#include "../../bench/hard-search/check-dag.cpp"

using namespace cert;
struct Path {
  Position pos;
  int clock = 0;
  void advance(std::string uci, int count = 0) {
    auto moves = legal(pos);
    check(!count || moves.count == count, "branch count");
    for (int i = 0; i < moves.count; ++i) {
      auto m = moves.items[i];
      if (code(m) == uci) {
        clock = zero(pos,m) ? 0 : clock+1;
        pos = play(pos,m);
        return;
      }
    }
    throw std::runtime_error("illegal prefix " + uci);
  }
  void follow(std::string line) {
    std::istringstream moves(line);
    for (std::string u; moves >> u;)
      advance(u);
  }
};

int main() try {
  Path p{parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1")};
  p.follow("c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5a2 a1a2 f8c5 "
           "c2h7 c5f2 h7g7 f2e1 g7h8 e1d2 h8g8 d2c1 g8e8 c1b2 a2b2 a7a5 "
           "e8e6 f7e6 e2e4 a5a4 b2b3 a4b3 b5b6 c7b6 f1a6 b8a6 g1e2 b3b2 h1c1");
  for (char promotion : std::string("nbrqk")) {
    auto q = p;
    q.advance(std::string("b2c1") + promotion, 5);
    q.advance("e2c1", 1);
    check(!q.clock && identity(q.pos) ==
          identity(parse("r1b5/8/np2p3/8/4P3/8/6PP/2N5 b - - 0 20")), "promotion");
  }
  p.follow("b2c1n e2c1");
  auto q = p;
  q.advance("c8b7",10);
  for (auto move : {"c1e2","h2h3","e2c3","c3d5"}) {
    q.advance(move);
    auto moves = legal(q.pos);
    check(moves.count == 1, "not forced");
    q.advance(code(moves.items[0]));
  }
  check(!q.pos.side && !legal(q.pos).count, "White win");
  std::ifstream inputs("positions.tsv");
  std::string line;
  int cases = 0;
  while (std::getline(inputs,line)) {
    q = p;
    auto at = line.find('\t');
    check(at != std::string::npos, "columns");
    q.follow(line.substr(0,at));
    std::string fen = line.substr(at+1), field;
    std::istringstream fields(fen);
    int half, full;
    check(bool(fields >> field >> field >> field >> field >> half >> full) &&
          half == q.clock && full == 22 && identity(q.pos) == identity(parse(fen)), "FEN");
    ++cases;
  }
  check(cases == 16, "cases");
  std::ifstream manifest("proofs.list");
  std::cout << "line,tree,states,choices,plies,quiet\n";
  int verified = 0;
  while (std::getline(manifest,line)) {
    auto at = line.find(' ');
    check(at != std::string::npos, "proof path");
    std::ifstream in(line.substr(0,at));
    check(bool(in), "proof file");
    q = p;
    auto path = line.substr(at+1);
    q.follow(path);
    Replay r{in};
    auto result = r.verify(q.pos,q.clock);
    std::cout << path << ',' << result.size << ',' << r.states.size() << ','
              << r.choices << ',' << result.height << ',' << r.maxQuiet << '\n';
    ++verified;
  }
  check(verified > 0, "no certificates");
  return 0;
} catch (std::exception &e) {
  std::cerr << e.what() << '\n';
  return 1;
}
