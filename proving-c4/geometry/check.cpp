// Lower bound via a separate relaxed blocker search, upper via bitboards.
#define LOCK_LIBRARY
#include "../../bench/knight/lock.cpp"
#include "../../src/board.hpp"
#include <sstream>
int predicted(unsigned s) {
  if (s & 66) return 2;                         // b or g
  if ((s & 160) == 160) return 4;               // f,h
  if ((s & 13) == 13) return 8;                 // a,c,d
  if ((s & 53) == 53) return 12;                // a,c,e,f
  if ((s & 32) || (s & 12) == 12) return 16;  // f or c,d
  return 0;
}
int main() {
  for (int p=0;p<64;++p) {
    if ((p/8+p%8)&1) light |= 1ULL<<p;
    for (int q=0;q<64;++q) {
      int a=q/8-p/8,b=q%8-p%8,d=a*a+b*b;
      if (d==1 || d==2 || d==5) adj[d==1?0:d==2?1:2][p]|=1ULL<<q;
    }
  }
  repeatFiles=true;
  std::string line;
  std::getline(std::cin,line);
  int witnesses=0;
  for(unsigned s=0;s<256;++s) {
    check(bool(std::getline(std::cin,line)),"missing row");
    std::istringstream in(line);
    unsigned mask; int n; uint64_t count; char comma;
    check(bool(in>>mask>>comma>>n>>comma>>count>>comma) && mask==s &&
          n==predicted(s),"wrong mask or minimum");
    capacity=n?n-1:16;
    solutions=visits=0;
    for(int p=0;p<64;++p)
      if ((light>>p)&1) visit(1ULL<<p,adj[1][p],0,s);
    check(solutions==0,"relaxation inconclusive");
    if(!n) continue;
    std::string fen;
    std::getline(in,fen);
    auto p=parse(fen);
    Board b(p);
    check(!b.turn && std::popcount(b.side[0])==n &&
          std::popcount(b.side[1])==1 && (b.side[1]&b.pieces[Bishop]&~light) &&
          (b.side[0]&b.pieces[Bishop]&light),"material");
    auto pawns=b.pieces[Pawn];
    check(std::popcount(pawns)<=8 && !(pawns & 0xff000000000000ffULL),
          "pawn count or rank");
    for(int i=0;i<64;++i)
      if(pawns>>i&1) check(s>>(i%8)&1,"file");
    MoveBuffer<MaxMoves> moves;
    expand(b,tables,moves);
    check(!moves.count,"not stalemate");
    ++witnesses;
  }
  check(!std::getline(std::cin,line),"extra rows");
  std::cout<<witnesses<<" stalemates, 256 lower bounds verified\n";
}
