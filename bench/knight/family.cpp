// Minimum White material for a stalemate against a lone dark bishop.
// Each file mask permits a subset of pawn files. No historical reachability
// requirement. Witnesses use the independent array move generator in fen.hpp.
#include "../../src/fen.hpp"
#include <array>
#include <bit>
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <string>
using namespace anti;
namespace {
using Bits = std::uint64_t;
constexpr Bits bit(int p) { return Bits(1) << p; }
struct Answer {
  int units = 0;
  unsigned files = 0;
  std::string witness;
};
struct Stock {
  // The distinguished light-squared bishop consumes its original slot.
  // free[3] and free[4] track the two original bishops separately.
  int free[5]={2,2,2,0,1}; // rooks, knights, king/queen, light, dark
  int pawns=8;
  unsigned files=0;
};
struct Search {
  Bits light = 0, required[3][64]{}, attacks[64]{};
  std::array<char,64> board{};
  std::uint64_t visits = 0;
  bool stockLimit=false, distinct=false;
  int limit;
  unsigned mask;
  Answer found;
  Search() {
    for (int i=0;i<64;++i) {
      if ((i/8+i%8)%2) light |= bit(i);
      for (int j=0;j<64;++j) {
        int u=j%8-i%8, v=j/8-i/8, d=u*u+v*v;
        if (d==1 || d==2 || d==5)
          required[d==1 ? 0 : d==2 ? 1 : 2][i] |= bit(j);
        if (v==1 && (u==1 || u==-1)) attacks[i] |= bit(j);
      }
    }
  }
  // Unassigned squares may contain stale scratch data. Emit just the
  // closure of the starting bishop and one consistent Black square.
  Answer witness(Bits white, Bits black) const {
    std::string fen;
    int n=0;
    unsigned files=0;
    for(int y=7;y>=0;--y) {
      int empty=0;
      for(int x=0;x<8;++x) {
        int p=8*y+x;
        if (!((white|black)&bit(p))) { ++empty; continue; }
        if (empty) fen+=char('0'+empty);
        empty=0;
        if (white&bit(p)) {
          fen+=board[p];
          ++n;
          if (board[p]=='P') files|=1u<<x;
        } else fen+='b';
      }
      if(empty) fen+=char('0'+empty);
      if(y) fen+='/';
    }
    fen+=" w - - 0 1";
    auto p=parse(fen);
    if (legal(p).count || n>limit || (files & ~mask))
      throw std::logic_error("invalid witness");
    return {n,files,fen};
  }
  bool visit(Bits white, Bits need, Bits black, Bits pawnAttacks, Stock left) {
    ++visits;
    need &= ~white;
    if ((need & black) || (pawnAttacks & black) ||
        std::popcount(white|need)>limit) return false;
    if (!need) {
      Bits options = black ? black : ~(white|light|pawnAttacks);
      if (!options) return false;
      found=witness(white,options & -options);
      return true;
    }
    int p=std::countr_zero(need);
    Bits next=white|bit(p);
    for(int t=0;t<(stockLimit ? 4 : 3);t++) {
      Stock budget=left;
      int index=t==0?0:t==1?((light&bit(p))?3:4):t==2?1:2;
      if(stockLimit) {
        if(budget.free[index]) --budget.free[index];
        else {
          // A promoted king or queen may be replaced by a rook.
          if(t==3 || !budget.pawns) continue;
          --budget.pawns;
        }
      }
      board[p]=t==3?(left.free[2]==2?'K':'Q'):"RBN"[t];
      Bits adjacent=t==3?(required[0][p]|required[1][p]):required[t][p];
      if(visit(next,need|adjacent,black,pawnAttacks,budget)) return true;
    }
    if(p<8 || p>=56 || !left.pawns || !(mask & (1u<<(p%8)))) return false;
    if(distinct && (left.files & (1u<<(p%8)))) return false;
    left.files|=1u<<(p%8);
    --left.pawns;
    board[p]='P';
    Bits stop=bit(p+8), danger=pawnAttacks|attacks[p];
    if(visit(next,need|stop,black,danger,left)) return true;
    return !(stop & (white|light)) && (!black || black==stop)
           && visit(next,need,stop,danger,left);
  }
  bool solve(int cap, unsigned allowed) {
    limit=cap;
    mask=allowed;
    for(int p=0;p<64;++p) {
      if(!(light&bit(p))) continue;
      board[p]='B';
      if(visit(bit(p),required[1][p],0,0,Stock{})) return true;
    }
    return false;
  }
};
}
int main(int argc,char **argv) try {
  Search s;
  if(argc==2 && std::string(argv[1])=="--inventory") s.stockLimit=true;
  else if(argc==2 && std::string(argv[1])=="--distinct") s.stockLimit=s.distinct=true;
  else if(argc!=1) throw std::logic_error("usage: family [--inventory|--distinct]");
  std::array<Answer,256> result{};
  std::array<Bits,256> work{};
  // Smaller submasks are encountered first. A transferred witness is
  // optimal because all smaller material limits have already been tried.
  for(int k=1;k<=16;++k) for(unsigned m=0;m<256;++m) {
    if(result[m].units) continue;
    for(unsigned i=1;i<=128;i<<=1) if((m&i)&&result[m^i].units) {
      result[m]=result[m^i];
      break;
    }
    if(result[m].units) continue;
    auto begin=s.visits;
    if(s.solve(k,m)) {
      if(s.found.units!=k) throw std::logic_error("non-minimum");
      result[m]=s.found;
    }
    work[m]+=s.visits-begin;
  }
  std::cout<<"allowed,minimum,used,visits,fen\n";
  for(unsigned i=0;i<256;++i) {
    auto &a=result[i];
    if((a.files & ~i) || (a.units && legal(parse(a.witness)).count))
      throw std::logic_error("invalid transfer");
    std::cout<<i<<','<<(a.units?std::to_string(a.units):">16")<<','
             <<a.files<<','<<work[i]<<','<<a.witness<<'\n';
  }
  std::cerr<<s.visits<<" visits\n";
  return 0;
} catch(const std::exception &e) {
  std::cerr<<e.what()<<'\n';
  return 1;
}
