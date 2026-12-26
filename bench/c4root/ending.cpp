// Bounded win search for small endings. Failures are unknown.
#include "../../src/board.hpp"
#include "../../src/fen.hpp"
#include <algorithm>
#include <iostream>
#include <fstream>
#include <memory>
using namespace anti;
struct Entry {
  uint64_t lo;
  uint16_t hi, move;
  uint8_t win, fail;
};
using Code = unsigned __int128;
Code key(const Board& b) {
  // Start with side and effective en passant file. Each occupied square
  // contributes a nonzero ten-bit digit: piece with color, then square.
  Code x = 2 * (1 + (b.ep < 0 ? 0 : (b.ep % 8 + 1))) + b.turn;
  for(int k=1;k<=6;k++)
    for(Bits a=b.pieces[k];a;a&=a-1){
      int s=low(a);
      x=x*1024+64*(k+8*bool(b.side[1]&bit(s)))+s;
    }
  return x;
}
unsigned pack(Move m){return m.from+64*m.to+4096*m.promotion;}
std::string uci(Move m) {
  std::string s;
  for(int i:{m.from,m.to}) {s+=char('a'+i%8);s+=char('1'+i/8);}
  if(m.promotion)s+=" pnbrqk"[m.promotion];
  return s;
}
uint64_t calls=0, budget, emitted=0;
int target;
std::unique_ptr<Entry[]> tt;
int bits;
bool visit(const Board& b,int left,std::ostream* out=nullptr) {
  if(++calls>budget)throw std::runtime_error("budget");
  Code k=key(b);
  uint64_t lo=k;uint16_t hi=k>>64;
  auto& e=tt[((lo+hi*0x51ed2705ULL)*0x9e3779b97f4a7c15ULL)>>(64-bits)];
  int hint=-1;
  if(e.lo==lo && e.hi==hi) {
    if(!out && e.win && e.win<=left+1)return true;
    if(e.fail>left)return false;
    hint=e.move;
  }
  MoveBuffer<192> l;
  expand(b,tables,l);
  bool attack=b.turn==target;
  if(l.count>192)throw std::runtime_error("capacity");
  if(l.count<=0 && (l.count==0)!=attack)return false;
  if(l.count>0 && !left)return false;
  if(out){
    if(++emitted>8000000)throw std::runtime_error("size");
    *out<<"{\"outcome\":\""<<(attack?"win":"loss")<<"\",\"children\":[";
  }
  int chosen=0;
  bool win=l.count<=0 || !attack;
  for(int j=0;j<l.count;++j)
    if(int(pack(l.moves[j]))==hint){std::swap(l.moves[j],l.moves[0]);break;}
  for(int j=0;j<l.count;++j) {
    Move m=l.moves[j]; Board child=b.after(m);
    bool ok=visit(child,left-1);
    if(ok && out) {
      if(j && !attack)*out<<',';
      *out<<"{\"move\":\""<<uci(m)<<"\",\"proof\":";
      if(!visit(child,left-1,out)) throw std::runtime_error("extract");
      *out<<"}";
    }
    if(ok==attack) {chosen=pack(m);win=ok;break;}
  }
  if(out)*out<<"]}";
  if(e.lo!=lo || e.hi!=hi)e={lo,hi,0,0,0};
  if(win && (!e.win || left+1<e.win)){e.win=left+1;if(attack)e.move=chosen;}
  if(!win && left+1>e.fail){e.fail=left+1;if(!attack)e.move=chosen;}
  return win;
}

int main(int argc,char**argv) try {
  if(argc!=6)return 1;
  std::string fen;std::getline(std::cin,fen);
  Board b(parse(fen));
  if(__builtin_popcountll(b.side[0]|b.side[1])>7)return 1;
  bits=std::stoi(argv[1]);budget=std::stoull(argv[2]);
  target=std::stoi(argv[3]);int depth=std::stoi(argv[4]);
  if(bits<1||bits>30||target<0||target>1||depth>96)return 1;
  tt.reset(new Entry[1ull<<bits]{});
  for(int i=b.turn!=target;i<=depth;i+=2){
    bool ok=visit(b,i);
    std::cerr<<i<<" "<<calls<<" "<<ok<<"\n";
    if(!ok)continue;
    std::ofstream f(argv[5]);
    if(!visit(b,i,&f))return 1;
    f<<"\n"; f.close();
    if(!f)return 1;
    std::cout<<"candidate,"<<i<<","<<calls<<","<<emitted<<"\n";return 0;
  }
  std::cout<<"unknown,"<<calls<<"\n";
}catch(std::exception& e){std::cerr<<e.what()<<"\n";return 2;}
