// Enumerate the smallest stalemated White army with a light bishop
// versus a single dark bishop, for each allowed White pawn-file set.
#include "../../src/fen.hpp"
#include <array>
#include <bit>
#include <iostream>
#include <stdexcept>
#include <string>
using namespace anti;
using Mask=uint64_t;
constexpr Mask bit(int p){ return Mask{1}<<p; }
struct Search {
  Mask steps[7][64]{}, dark=0;
  Position pos{};
  uint64_t visits=0;
  int files, best=17, limit;
  std::string example;
  explicit Search(int allowed):files(allowed) {
    for(int i=0;i<64;++i){
      if((i/8+i%8)%2==0) dark|=bit(i);
      for(int j=0;j<64;++j){
        int x=j%8-i%8,y=j/8-i/8;
        switch(x*x+y*y){
          case 1:steps[Rook][i]|=bit(j);break;
          case 2:steps[Bishop][i]|=bit(j);break;
          case 5:steps[Knight][i]|=bit(j);break;
        }
        if(y==1 && x*x==1) steps[Pawn][i]|=bit(j);
      }
    }
  }
  std::string fen() const {
    std::string s;
    for(int y=7;y>=0;--y){
      int n=0;
      for(int x=0;x<8;++x){
        auto pc=pos.squares[8*y+x];
        if(!pc){++n;continue;}
        if(n) s+=char('0'+n);
        n=0;
        s+=" PNBRQK  pnbrqk"[pc];
      }
      if(n) s+=char('0'+n);
      if(y) s+='/';
    }
    return s+" w - - 0 1";
  }
  void visit(Mask own,Mask need,Mask black,Mask attacked,int pawns){
    ++visits;
    need &= ~own;
    if((need&black) || (black&attacked) ||
       std::popcount(own|need)>limit || best<=limit) return;
    if(!need){
      Mask room=(black?black:dark)&~(own|attacked);
      if(!room) return;
      int j=std::countr_zero(room);
      pos.squares[j]=8|Bishop;
      example=fen();
      if(legal(parse(example)).count) throw std::logic_error(example);
      best=std::popcount(own);
      pos.squares[j]=0;
      return;
    }
    int p=std::countr_zero(need);
    own|=bit(p);
    for(auto t:{Bishop,Rook,Knight}){
      pos.squares[p]=t;
      visit(own,need|steps[t][p],black,attacked,pawns);
    }
    if(p>=8 && p<56 && (files & (1<<(p%8))) && pawns<8){
      pos.squares[p]=Pawn;
      auto stop=bit(p+8);
      attacked|=steps[Pawn][p];
      visit(own,need|stop,black,attacked,pawns+1);
      if((stop&dark) && !(stop&own) && (!black || black==stop))
        visit(own,need,stop,attacked,pawns+1);
    }
    pos.squares[p]=0;
  }
  void run(){
    for(limit=1;limit<=16 && best==17;++limit){
      for(int p=0;p<64 && best==17;++p) if(!(bit(p)&dark)){
        pos.squares[p]=Bishop;
        visit(bit(p),steps[Bishop][p],0,0,0);
        pos.squares[p]=0;
      }
    }
    std::cout<<files<<','<<(best==17?0:best)<<','<<visits<<','<<example<<std::endl;
  }
};
int main(){
  std::cout<<"allowed,minimum_or_zero,visits,witness\n";
  for(int files=0;files<256;++files) Search(files).run();
}
