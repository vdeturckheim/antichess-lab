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
  // nh1/verify.sh checks g3h1. Require at least one Black strategy
  // after each pawn move in the manifests checked by the table scripts.
  std::string row;
  std::ifstream e("e5/black/table.list");
  bool found=false;
  while(std::getline(e,row)) {
    auto path=row.substr(row.find(' ')+1);
    if(path==base+" e2g3 c8f8 e4e5 d7a4") found=true;
  }
  check(found,"missing 23.e5 Ba4");
  std::ifstream h("h4/results.csv");
  found=false;
  while(std::getline(h,row))
    if(row.starts_with("a6b4,black,nonloss-if-wdl,")) found=true;
  check(found,"missing 23.h4 Nb4");
  std::ifstream g("h5/black/table.list");
  check(std::getline(g,row) && row=="root.txt "+base+" e2g1 d7a4 h2h4 c8f8 h4h5","missing 24.h5");
  std::cout<<"20...Bd7 excludes a forced White win under the checked table values\n";
} catch(const std::exception &e) {
  std::cerr<<e.what()<<'\n';
  return 1;
}
