// Replay from the confirmed 27.hxg5 board. Count only reversible moves
// in quiet runs. A pawn move or capture at clock 99 resets it to zero.
#define CERT_LIBRARY
#define CERT_WIDE
#define CERT_EXACT_QUIET
#include "../../../../bench/hard-search/check-dag.cpp"
#include "../../path.hpp"

std::string decimal(TreeSize n) {
  std::string digits;
  do {
    digits.insert(digits.begin(),char('0'+n%10));
    n/=10;
  } while(n);
  return digits;
}

int main(int argc,char **argv) try {
  check(argc==2,"expected bishop move");
  Path p{parse("8/8/np2p3/1b2P1P1/8/8/8/8 b - - 0 27")};
  p.advance(argv[1]);
  p.advance("g5g6",1);
  p.advance("b6b5");
  p.advance("g6g7",1);
  p.advance("b5b4");
  p.advance("g7g8k",5);
  check(!p.clock,"promotion clock");
  Replay r{std::cin};
  auto stats=r.verify(p.pos,p.clock);
  std::cout << argv[1] << ',' << decimal(stats.size) << ',' << r.states.size()
            << ',' << r.choices << ',' << stats.height << ',' << r.maxQuiet << '\n';
} catch(const std::exception &e) {
  std::cerr<<e.what()<<'\n';
  return 1;
}
