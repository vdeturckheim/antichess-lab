#define CERT_LIBRARY
#include "../../bench/hard-search/check-dag.cpp"
#include "path.hpp"
#include <set>

int main() try {
  std::ifstream list("proofs.list");
  std::set<std::string> proved;
  for(std::string row; std::getline(list,row);)
    proved.insert(row.substr(row.find(' ')+1));
  auto remaining = [&](std::string line, int count, std::set<std::string> expected) {
    Path p{parse("r1b5/8/np2p3/8/4P3/8/6PP/2N5 b - - 0 20")};
    p.follow(line);
    auto moves=legal(p.pos);
    check(!p.pos.side && moves.count==count, "branch count");
    std::set<std::string> open;
    for(int i=0;i<moves.count;i++){
      auto u=code(moves.items[i]);
      if(!proved.contains(line+" "+u)) open.insert(u);
    }
    check(open==expected,"unexpected uncovered White move");
  };
  const std::string base="c8d7 c1e2 a8c8";
  remaining("c8d7",9,{"c1e2"});
  remaining(base,11,{"e2g1","e2g3"});
  remaining(base+" e2g3 c8f8",8,{"e4e5","g3h1","h2h4"});
  remaining(base+" e2g1 d7a4",8,{"h2h4"});
  remaining(base+" e2g1 d7a4 h2h4 c8f8",7,{"h4h5"});
  // nh1/verify.sh checks g3h1. The three pawn continuations must
  // each have a strict Black win, never just a non-loss.
  auto strict = [](std::string file, std::string move) {
    std::ifstream in(file);
    for (std::string row; std::getline(in,row);)
      if (row.starts_with(move+",black,win-if-wdl,")) return;
    throw std::runtime_error("missing strict win in "+file);
  };
  strict("e5/ba4/results.csv","d7a4");
  strict("h4/results.csv","d7a4");
  strict("h5/rc8/results.csv","f8c8");
  std::cout<<"20...Bd7 wins under the checked table values\n";
} catch(const std::exception &e) {
  std::cerr<<e.what()<<'\n';
  return 1;
}
