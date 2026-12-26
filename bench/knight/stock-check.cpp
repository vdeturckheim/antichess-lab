// Check the proposed file-mask threshold table independently of family.cpp.
// Upper bounds use actual FENs. Lower bounds use reverse-order placement,
// explicit piece counts and a superset of all possible stalemates.
#include "../../src/fen.hpp"
#include <algorithm>
#include <array>
#include <bit>
#include <cstdint>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
using namespace anti;
namespace {
using Mask=std::uint64_t;
constexpr Mask sq(int n){return Mask{1}<<n;}
bool pale(int i){return (i/8+i%8)%2;}
void require(bool test){if(!test)throw std::logic_error("check failed");}
// White pawn demands are assigned injectively to the original eight files.
void witness(unsigned allowed,int units,unsigned used,const std::string &fen,bool distinct) {
  auto p=parse(fen);
  require(!p.side && !legal(p).count);
  int light=0,dark=0,black=0,white=0,other[7]{};
  unsigned seen=0;
  std::array<std::array<int,8>,8> cost{};
  int np=0;
  for(int i=0;i<64;++i) {
    auto v=p.squares[i];
    if(!v)continue;
    if(color(v)) {
      require(kind(v)==Bishop && !pale(i));
      ++black;
      continue;
    }
    ++white;
    if(kind(v)==Pawn) {
      int file=i%8, steps=i/8-1;
      require(steps>=0&&steps<=5&&np<8);
      require(!distinct || !(seen&(1u<<file)));
      seen|=1u<<file;
      for(int j=0;j<8;++j) {
        int d=std::abs(file-j);
        cost[np][j]=d<=steps?d:100;
      }
      ++np;
    } else if(kind(v)==Bishop) {
      if(pale(i))++light;else ++dark;
    } else ++other[kind(v)];
  }
  require(black==1 && white==units && light && seen==used && !(seen&~allowed));
  // Promotion to a light bishop needs a,c,e,g on rank eight.
  for(int colorIndex:{0,1}) {
    int n=colorIndex?dark:light;
    for(int k=1;k<n;++k) {
      require(np<8);
      for(int j=0;j<8;++j)cost[np][j]=(j%2)!=colorIndex;
      ++np;
    }
  }
  for(int t:{int(Rook),int(Knight),int(Queen),int(King)})
    np+=std::max(0,other[t]-((t==Rook||t==Knight)?2:1));
  require(np<=8);
  int dp[256];
  std::fill_n(dp,256,100);
  dp[0]=0;
  int best=100;
  for(unsigned m=0;m<256;++m) {
    int i=std::popcount(m);
    if(i==np)best=std::min(best,dp[m]);
    if(i>=np)continue;
    for(int j=0;j<8;++j)
      if(!(m&(1u<<j)))dp[m|(1u<<j)]=std::min(dp[m|(1u<<j)],dp[m]+cost[i][j]);
  }
  require(best<=15);
}
int threshold(unsigned m,bool distinct) {
  if(m&66)return 2;
  if((m&160)==160)return 4;
  if((m&13)==13)return 8;
  if((m&53)==53)return distinct?13:12;
  return 17;
}
// Necessary constraints only. If the enemy square has not been fixed,
// do not insist on finding a place for the lone enemy bishop.
struct Lower {
  enum {BP,BD,RR,NN,KQ};
  Mask neighbors[5][64]{};
  int count[5]{};
  unsigned files;
  int limit;
  bool distinct;
  std::uint64_t visits=0;
  Lower() {
    for(int p=0;p<64;++p)for(int q=0;q<64;++q) {
      int u=std::abs(p%8-q%8),v=std::abs(p/8-q/8);
      if(u==1 && v==1)neighbors[BP][p]|=sq(q);
      if(u+v==1)neighbors[RR][p]|=sq(q);
      if(u*v==2 && u+v==3)neighbors[NN][p]|=sq(q);
    }
    for(int p=0;p<64;++p) {
      neighbors[BD][p]=neighbors[BP][p];
      neighbors[KQ][p]=neighbors[BP][p]|neighbors[RR][p];
    }
  }
  bool visit(Mask occupied,Mask needed,unsigned used,int pawns,Mask enemy=0,Mask danger=0) {
    ++visits;
    if(enemy&(needed|occupied|danger))return false;
    needed &= ~occupied;
    if(std::popcount(occupied|needed)>limit)return false;
    int spent=pawns+std::max(0,count[BP]-1)+std::max(0,count[BD]-1)
             +std::max(0,count[RR]-2)+std::max(0,count[NN]-2)+std::max(0,count[KQ]-2);
    if(spent>8)return false;
    if(!needed)return true;
    int p=63-std::countl_zero(needed);
    Mask next=occupied|sq(p);
    for(int t:{pale(p)?BP:BD,RR,NN,KQ}) {
      ++count[t];
      bool possible=visit(next,needed|neighbors[t][p],used,pawns,enemy,danger);
      --count[t];
      if(possible)return true;
    }
    unsigned file=1u<<(p%8);
    if(p>=8 && p<56 && (file&files) && !(distinct&&(file&used))) {
      Mask block=sq(p+8);
      if (p%8) danger|=sq(p+7);
      if (p%8<7) danger|=sq(p+9);
      if(visit(next,needed|block,used|file,pawns+1,enemy,danger))return true;
      if(!pale(p+8)&&(!enemy||enemy==block)
         &&visit(next,needed,used|file,pawns+1,block,danger))return true;
    }
    return false;
  }
  bool possible(unsigned mask,int cap,bool unique) {
    files=mask;
    limit=cap;
    distinct=unique;
    count[BP]=1;
    for(int i=0;i<64;++i)
      if(pale(i)&&visit(sq(i),neighbors[BP][i],0,0))return true;
    return false;
  }
};
}
int main(int argc,char **argv) try {
  bool unique=argc==2 && std::string(argv[1])=="--distinct";
  require(argc==1||unique);
  std::string line;
  std::getline(std::cin,line);
  require(line=="allowed,minimum,used,visits,fen");
  int witnesses=0;
  for(unsigned i=0;i<256;++i) {
    require(bool(std::getline(std::cin,line)));
    std::replace(line.begin(),line.end(),',',' ');
    std::istringstream in(line);
    unsigned mask,used;
    std::uint64_t visits;
    std::string minimum,fen;
    require(bool(in>>mask>>minimum>>used>>visits)&&mask==i);
    int n=threshold(mask,unique);
    require(minimum==(n>16?">16":std::to_string(n)));
    if(n<=16) {
      std::getline(in>>std::ws,fen);
      witness(i,n,used,fen,unique);
      ++witnesses;
    }
  }
  require(!std::getline(std::cin,line));
  Lower s;
  int tests=0;
  for(int k:{1,3,7,unique?12:11,16})for(unsigned i=0;i<256;++i) {
    if(threshold(i,unique)<=k)continue;
    bool maximal=true;
    for(unsigned f=1;f<=128;f<<=1)
      if(!(i&f)&&threshold(i|f,unique)>k)maximal=false;
    if(!maximal)continue;
    if(s.possible(i,k,unique)) {
      std::cerr<<"candidate "<<i<<" "<<k<<'\n';
      return 1;
    }
    ++tests;
  }
  std::cout<<witnesses<<" witnesses, "<<tests<<" maximal exclusions, "
           <<s.visits<<" visits\n";
  return 0;
} catch(const std::exception &e) {
  std::cerr<<e.what()<<'\n';
  return 1;
}
