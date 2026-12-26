// Generate the approach and audit each supplied strategy with the array checker.
#define CERT_LIBRARY
#include "check-dag.cpp"
#include <filesystem>
#include <set>
using namespace cert;
using namespace std;
struct Node {
  Position board;
  int clock = 0;
  Node step(string uci, bool only = false) const {
    auto moves = legal(board);
    if (only) check(moves.count == 1, "unexpected alternative");
    for (int i=0; i<moves.count; ++i) {
      auto m = moves.items[i];
      if (code(m) == uci)
        return {play(board,m), zero(board,m) ? 0 : clock+1};
    }
    throw runtime_error("illegal approach move " + uci);
  }
  Node line(string path) const {
    Node n = *this;
    istringstream in(path);
    for (string move; in >> move;) n = n.step(move);
    return n;
  }
  void same(Node n) const {
    check(cert::identity(board)==cert::identity(n.board) && clock==n.clock, "different states");
  }
};

set<string> seen;
void replay(Node n, string name) {
  check(!n.board.side, "expected White");
  string file = name + ".dag";
  ifstream input("streams/"+file);
  check(bool(input) && seen.insert(file).second, "stream");
  Replay verifier{input};
  auto stats = verifier.verify(n.board,n.clock);
  cout << name << ",white," << stats.size << ',' << verifier.states.size()
       << ',' << verifier.choices << ',' << stats.height << ',' << verifier.maxQuiet << '\n';
}

int main() try {
  Node start{parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1")};
  auto kd1 = start.line("c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 "
                        "e1d2 g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6 e8d8 d2d1");
  auto bg7 = kd1.line("d7c5 b4c5 g7g5 c1g5 f8g7");
  bg7.same(kd1.line("g7g5 c1g5 d7c5 b4c5 f8g7"));
  auto root = bg7.line("g5e7 d8e7 a2a3");
  auto replies = legal(root.board);
  check(replies.count==26 && root.board.side, "Ra3 reply count");
  set<string> names;
  for (int i=0; i<replies.count; ++i) names.insert(code(replies.items[i]));
  cout << "path,result,nodes,states,choices,height,max_quiet\n";
  for (auto move : names) {
    auto child = root.step(move);
    if (move=="g7c3" || move=="g7a1") {
      cout << move << ",open,,,,,\n";
      auto rook = "a3" + move.substr(2);
      auto kd6 = child.step(rook,true).step("e7d6");
      kd6.step("c5d6",true).same(root.step("e7d6").step("c5d6",true)
                               .step(move).step(rook,true));
      replay(kd6,move+rook+"e7d6");
    } else replay(child,move);
  }
  for (auto &f : filesystem::directory_iterator("streams"))
    check(seen.contains(f.path().filename().string()), "unused stream");
} catch (exception &e) {
  cerr << e.what() << '\n';
  return 1;
}
