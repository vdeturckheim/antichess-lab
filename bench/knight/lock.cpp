// Geometric obstruction to White stalemate against a lone dark bishop.
// Superset of reachable placements. Forget all but one light bishop and
// overapproximate other mobile types by rook, knight or bishop adjacency.
#include <bit>
#include <cstdint>
#include <iostream>
using U = std::uint64_t;
U light, adj[3][64];
U visits{}, solutions{};
unsigned allowed = 0x91;
int capacity = 6;
bool repeatFiles = false;

void visit(U white, U need, U black, unsigned files) {
  ++visits;
  need &= ~white;
  if ((need & black) || std::popcount(white | need)>capacity) return;
  if (!need) {
    ++solutions;
    if (!repeatFiles && solutions <= 5) std::cout << "possible " << white << ' ' << black << '\n';
    return;
  }
  int p = std::countr_zero(need);
  U next = white | (1ULL<<p);
  for (U mask : {adj[0][p], adj[1][p], adj[2][p]})
    visit(next, need | mask, black, files);
  unsigned file=1u<<(p%8);
  if (p>=8 && p<56 && (files & file)) {
    U stop=1ULL<<(p+8);
    visit(next, need|stop, black, repeatFiles ? files : files^file);
    if (!(stop & (white | light)) && (!black || stop==black))
      visit(next, need, stop, repeatFiles ? files : files^file);
  }
}
#define CERT_LIBRARY
#include "../hard-search/check-dag.cpp"
using namespace cert;
std::string rook;
int leaves, forks, rookHits;
bool holds(const Position& p, int remaining) {
  auto moves = legal(p);
  int n=0, enemy=0, files=0;
  bool bishop=false, opposite=false;
  for(int i=0;i<64;++i) {
    auto x=p.squares[i];
    if (!x) continue;
    if(color(x)) {
      ++enemy;
      opposite |= kind(x)==Bishop && !(light>>i&1);
    } else {
      ++n;
      bishop |= kind(x)==Bishop && (light>>i&1);
      if(kind(x)==Pawn) {
        check(i>=8 && i<56,"pawn");
        auto bit=1<<(i%8);
        files|=files & bit ? 256 : bit;
      }
    }
  }
  if (!n || !enemy) return !enemy;
  if (!moves.count) return p.side;
  if(enemy==1 && opposite && bishop && n<=6) {
    if (unsigned(files) & ~allowed) return false;
    ++leaves;
    return true;
  }
  if(!remaining) {
    if (rook.empty()) return false;
    std::ifstream in(rook);
    Replay r{in};
    r.verify(p,0);
    ++rookHits;
    return true;
  }
  ++forks;
  for(int i=0;i<moves.count;++i) {
    auto m=moves.items[i];
    if(p.side && m.promotion && m.promotion!=((m.to==6)?Bishop:Rook))
      continue;
    bool success=holds(play(p,m),remaining-1);
    if(success==bool(p.side)) return success;
  }
  return !p.side;
}
// Reach the obstruction or the independent Black win by force. White's
// only branching choice here is the target of the capture on move 19.
void prefix(const Position &p, int ply, bool takesKing, const char *alt) {
  if(ply==11) {
    if (takesKing) {
      check(identity(p)==identity(parse("8/3B3p/P6p/5p2/8/8/1R2P2P/3K2R1 w - f6 0 21")),"diverged");
      check(holds(p,10),"failed");
    } else {
      std::ifstream in(alt);
      Replay r{in};
      auto stats=r.verify(p,1);
      std::cout << "19.Bxf7 Black proof size " << stats.size << '\n';
    }
    return;
  }
  auto moves=legal(p);
  check(moves.count>0,"premature terminal");
  if(p.side) {
    const char* selected[]={"g8g2","e7d5","f8c5","c5f2","f2g1",takesKing?"f7f5":"h6h5"};
    for(int i=0;i<moves.count;++i) {
      auto m=moves.items[i];
      if(code(m)==selected[ply/2]) {
        prefix(play(p,m),ply+1,takesKing,alt);
        return;
      }
    }
    check(false,"illegal defense");
  } else {
    for(int i=0;i<moves.count;++i) {
      auto m=moves.items[i];
      prefix(play(p,m),ply+1,takesKing||code(m)=="e6d7",alt);
    }
  }
}
// Given a legal prefix, pick one Black continuation. White captures in
// this sequence must be forced, checked explicitly against the generator.
Position step(const Position &p, const char *move) {
  auto moves=legal(p);
  check(p.side || moves.count==1,"non-forced White reply");
  for (int j=0;j<moves.count;++j)
    if(code(moves.items[j])==move) return play(p,moves.items[j]);
  throw std::runtime_error("illegal move");
}
void excludeG4(const std::string &dir, const std::string &early) {
  auto root=parse("6n1/P3k3/8/2P2p2/3K4/7N/6PR/5B2 w - f6 0 26");
  auto moves=legal(root);
  check(moves.count==25,"expected 25 choices");
  Position p;
  int earlyWins=0;
  bool found=false;
  for(int j=0;j<moves.count;++j) {
    auto m=moves.items[j];
    if(code(m)=="d4e4") continue;
    if(code(m)=="g2g4") {
      p=step(play(root,m),"f5g4");
      found=true;
      continue;
    }
    std::ifstream in(early+"/"+std::to_string(j+1)+".dag");
    check(bool(in),"missing cBlack12 stream");
    Replay r{in};
    r.verify(play(root,m),zero(root,m)?0:1);
    ++earlyWins;
  }
  check(found && earlyWins==23,"branch count");
  moves=legal(p);
  check(moves.count==31,"expected 31 choices");
  int verified=0;
  for(int i=0;i<moves.count;++i) {
    auto m=moves.items[i];
    auto q=play(p,m);
    if(code(m)=="h3g1" || code(m)=="h3g5") {
      for(auto move:{"g8h6","h2h6","e7f6","h6f6","g4g3"}) q=step(q,move);
      auto replies=legal(q);
      check(replies.count==(code(m)=="h3g5" ? 39 : 36),"replies");
      forks=leaves=0;
      for(int j=0;j<replies.count;++j)
        check(holds(play(q,replies.items[j]),5),"open after g3");
      std::cout << code(m) << " no White win, " << replies.count << " replies, "
                << forks << " interior nodes, " << leaves << " obstruction leaves\n";
    } else {
      std::ifstream in(dir+"/"+std::to_string(i+1)+".dag");
      check(bool(in),"missing cBlack11 stream");
      Replay r{in};
      r.verify(q,zero(p,m)?0:1);
      ++verified;
    }
  }
  std::cout << "26.g4 no White win, " << verified << " additional Black proofs\n";
  std::cout << "26.Ke4 necessary for White win, " << earlyWins << " further Black proofs\n";
}
// Verify matching stalemate examples separately with the array generator.
// They are positions under the rules, with no reachability assertion.
void witness(const char *fen, unsigned files, int count) {
  auto p=parse(fen);
  check(!p.side && !legal(p).count,"expected White stalemate");
  int ours=0, theirs=0;
  unsigned seen=0;
  bool bishop=false;
  for(int i=0;i<64;++i) {
    auto piece=p.squares[i];
    if (!piece) continue;
    if (color(piece)) {
      check(kind(piece)==Bishop && !(light>>i&1),"expected dark bishop");
      ++theirs;
    } else {
      if (kind(piece)==Bishop && (light>>i&1)) bishop=true;
      if (kind(piece)==Pawn) seen|=1u<<(i%8);
      ++ours;
    }
  }
  check(ours==count && theirs==1 && bishop && seen==files,"witness material");
}
void families() {
  repeatFiles=true;
  capacity=7;
  int excluded=0;
  U work=0;
  for(unsigned files=0;files<256;++files) {
    visits=solutions=0;
    for(int p=0;p<64;++p)
      if(light>>p&1) visit(1ULL<<p,adj[1][p],0,files);
    work+=visits;
    bool clear=!(files & 0x42) && (files & 0xa0)!=0xa0;
    check((!solutions)==clear,"seven-unit mask");
    excluded+=clear;
  }
  std::cout << excluded << " of 256 allowed file masks exclude stalemate up to seven units, "
            << work << " visits\n";
  witness("Bb6/1P6/8/8/8/8/8/8 w - - 0 1",2,2);
  witness("8/8/8/8/8/6b1/6P1/7B w - - 0 1",64,2);
  witness("5bBR/5P1P/8/8/8/8/8/8 w - - 0 1",160,4);
  witness("B1Bb4/PBRP4/P1P5/8/8/8/8/8 w - - 0 1",13,8);
  std::cout << "four stalemate witnesses verified\n";
  visits=solutions=0;
  capacity=16;
  for(int p=0;p<64;++p)
    if(light>>p&1) visit(1ULL<<p,adj[1][p],0,0);
  check(!solutions,"pawnless candidate");
  std::cout << "pawnless through 16 units, " << visits << " visits, no candidates\n";
}
#ifndef LOCK_LIBRARY
int main(int argc,char** argv) try {
  for (int p=0;p<64;++p) {
    if ((p/8+p%8)&1) light |= 1ULL<<p;
    for (int q=0;q<64;++q) {
      int a=q/8-p/8,b=q%8-p%8;
      int d=a*a+b*b;
      if (d==1 || d==2 || d==5) adj[d==1?0:d==2?1:2][p]|=1ULL<<q;
    }
  }
  if(argc==1) { families(); return 0; }
  check(argc==5,"need bBlack4/1.dag bBlack5/1.dag cBlack11 cBlack12");
  rook=argv[1];
  for (int p=0;p<64;++p)
    if ((light>>p)&1) visit(1ULL<<p,adj[1][p],0,0x91);
  std::cout << "visited " << visits << ", candidate locks " << solutions << '\n';
  check(!solutions,"potential stalemate");
  prefix(parse("5br1/3knp1p/P3p2p/2P5/8/8/1R2PPPP/3K1BNR b - - 1 15"),0,false,argv[2]);
  std::cout << "no White win, " << forks << " interior nodes, " << leaves
            << " obstruction leaves, " << rookHits << " rook verifications\n";
  // On the g5 path a second obstruction applies with a- and c-pawns.
  // All replies here are explored without a proof stream.
  allowed=0x05;
  visits=solutions=leaves=forks=rookHits=0;
  rook.clear();
  for (int p=0;p<64;++p)
    if ((light>>p)&1) visit(1ULL<<p,adj[1][p],0,allowed);
  std::cout << "visited " << visits << ", candidate locks " << solutions << '\n';
  check(!solutions,"potential stalemate");
  excludeG4(argv[3],argv[4]);
  families();
} catch(const std::exception& e) {
  std::cerr << e.what() << '\n';
  return 1;
}
#endif
