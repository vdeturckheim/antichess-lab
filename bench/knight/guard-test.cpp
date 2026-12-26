// Check both orientations against enumerated actual White stalemates.
// Also exercise the synthetic-stock fallback and one-sided lower bounds.
#include "../../src/fen.hpp"
#include "guard.hpp"
#include <fstream>
#include <iostream>
#include <string>
using namespace anti;
namespace {
void test(std::string fen,bool expected) {
  auto p=parse(fen);
  for(int i=0;i<2;++i) {
    if (guard::blocked(Board(p))!=expected) throw std::logic_error(fen);
    for(int j=0;j<64;++j)
      if(j<(j^7))std::swap(p.squares[j],p.squares[j^7]);
  }
}
}
int main(int argc,char**argv) try {
  if(argc!=3) throw std::logic_error("need stock.csv distinct.csv");
  int n=0;
  for(int i=1;i<3;++i) {
    std::ifstream in(argv[i]);
    std::string line;
    std::getline(in,line);
    while(std::getline(in,line)) {
      auto fen=line.substr(line.rfind(',')+1);
      if(fen.empty())continue;
      if(legal(parse(fen)).count)throw std::logic_error("not stalemate");
      test(fen,false);
      ++n;
    }
  }
  if(n!=430)throw std::logic_error("missing witnesses");
  test("8/8/8/8/8/6b1/8/7B w - - 0 1",true);
  test("8/8/8/8/8/6b1/PP6/7B w - - 0 1",false);
  test("8/8/8/8/8/6b1/P1P5/7B w - - 0 1",true);
  test("8/8/8/8/8/6b1/5P1P/7B w - - 0 1",true);
  test("8/8/8/8/8/6b1/5P1P/6RB w - - 0 1",false);
  test("8/8/8/8/8/7b/8/7B w - - 0 1",false);
  test("8/8/8/8/8/6b1/6p1/7B w - - 0 1",false);
  test("B1Bb4/1BRP4/B1P5/1BP5/B1P5/1BP5/B1P5/1B6 w - - 0 1",false);
  test("KBB1Bb2/RBRBRP2/P1P1P3/8/8/8/8/8 w - - 0 1",false);
  test("1BB1Bb2/RBRBRP2/P1P1P3/8/8/8/8/8 w - - 0 1",true);
  std::cout<<n<<" witnesses, 10 fixtures, both orientations passed\n";
  return 0;
} catch(const std::exception&e) {
  std::cerr<<e.what()<<'\n';
  return 1;
}
