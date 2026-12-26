// Independent array-based verifier for depth-first strategy streams.
// Reads UCI choices only. No search graph, hashes or child links supplied.
#include "fen.hpp"
#include <algorithm>
#include <cstring>
#include <fstream>
#include <iostream>
#include <limits>
#include <unordered_map>
#include <unordered_set>
#include <vector>

namespace cert {
using namespace anti;
int target;bool partial,coinductive,requireWin;std::unordered_set<std::string> history;
std::ofstream detail;
std::string show(Position p){
 std::string s;int gap=0;
 for(int y=7;y>=0;y--){for(int x=0;x<8;x++){
  int pc=p.squares[x+8*y];
  if(!pc)gap++;else{if(gap)s+=char(48+gap);gap=0;s+=" PNBRQK  pnbrqk"[pc];}
 }if(gap)s+=char(48+gap);gap=0;if(y)s+="/";}
 s+=p.side?" b - ":" w - ";
 if(p.ep<0)s+="-";else{s+=char(97+p.ep%8);s+=char(49+p.ep/8);}
 return s+" 0 1";
}
struct Stats {
  __uint128_t size = 0;
  int height = 0, quiet = 0;
  Move choice{};
};
void check(bool ok, const char *msg) {
  if (!ok)
    throw std::runtime_error(msg);
}
std::string code(Move m) {
  std::string s{char('a' + m.from % 8), char('1' + m.from / 8),
                char('a' + m.to % 8), char('1' + m.to / 8)};
  if (m.promotion)
    s += " pnbrqk"[m.promotion];
  return s;
}
std::string identity(const Position &p) {
  static_assert(sizeof(Position) == 66);
  return {reinterpret_cast<const char *>(&p), sizeof p};
}
bool zero(const Position &p, Move m) {
  return kind(p.squares[m.from]) == Pawn || p.squares[m.to];
}
struct Replay {
  std::istream &stream;
  std::unordered_map<std::string, Stats> states;
  std::vector<Position> ep;
  size_t choices = 0;
  size_t backedges = 0;
  int maxQuiet = 0;
  std::unordered_set<std::string> frontier;
  Stats visit(Position p, int depth = 0,bool fresh=false) {
    check(depth <= 512, "depth");
    auto norm=p; norm.ep=-1; check(!history.contains(identity(norm)), "repetition");
    check(fresh || !frontier.contains(identity(p)), "frontier without reset");
    auto [it, added] = states.try_emplace(identity(p));
    Stats &entry = it->second;
    if (!added) {
      if (!entry.size && coinductive) { ++backedges; return Stats{1}; }
      check(entry.size > 0, "cycle");
      return entry;
    }
    if (!coinductive && p.ep >= 0)
      ep.push_back(p);
    bool enemy = false;
    for (auto pc : p.squares)
      if (pc && color(pc) != p.side)
        enemy = true;
    auto moves = legal(p);
    Stats result{1};
    if (!enemy || !moves.count) {
      check(enemy == (p.side==cert::target), "opponent terminal");
      return entry = result;
    }
    std::string text;
    if(partial || p.side==cert::target)
      check(bool(std::getline(stream,text)), "truncated strategy");
    if(partial && text=="*"){
      check(fresh,"not a reset");
      frontier.insert(identity(p));
      std::cerr<<(requireWin?(cert::target?"blackWin":"whiteWin"):cert::target?"black":"white")<<"\t"<<show(p)<<"\n";
      return entry=result;
    }
    if(p.side==cert::target){
      int j = 0;
      while (j < moves.count && text != code(moves.items[j]))
        ++j;
      check(j < moves.count, "illegal choice");
      ++choices;
      result.choice = moves.items[0] = moves.items[j];
      moves.count = 1;
    } else {
      check(!partial || text=="-", "expected opponent turn");
      std::sort(moves.items, moves.items + moves.count,
                [](Move a, Move b) { return code(a) < code(b); });
    }
    for (int j = 0; j < moves.count; j++) {
      auto m = moves.items[j];
      auto child = visit(play(p, m), depth + 1,zero(p,m));
      if(requireWin && depth==0 && detail.is_open()){
        std::string n;for(auto x=child.size;x;x/=10)n.insert(n.begin(),char(48+x%10));
        detail<<code(m)<<","<<code(child.choice)<<","<<n<<","<<child.height<<"\n";
      }
      check(child.size <= std::numeric_limits<__uint128_t>::max() - result.size,
            "size overflow");
      result.size += child.size;
      result.height = std::max(result.height, 1 + child.height);
      if (!zero(p, m))
        result.quiet = std::max(result.quiet, 1 + child.quiet);
    }
    check(coinductive || result.quiet <= 99, "quiet draw risk");
    check(result.height <= 512, "length");
    maxQuiet = std::max(maxQuiet, result.quiet);
    return entry = result;
  }
  // Different EP bytes can describe the same pieces and side. A return
  // to an EP position with EP cleared can use only reversible moves.
  void noRepeat(Position p, const std::string &target,
                std::unordered_set<std::string> &seen) const {
    auto key = identity(p);
    check(key != target, "repeated board after loss of en passant");
    if (!seen.insert(key).second)
      return;
    auto &state = states.at(key);
    if (!state.height)
      return;
    auto moves = legal(p);
    if (p.side==cert::target) {
      moves.count = 1;
      moves.items[0] = state.choice;
    }
    for (int i = 0; i < moves.count; i++) {
      auto m = moves.items[i];
      if (!zero(p, m))
        noRepeat(play(p, m), target, seen);
    }
  }
  Stats verify(Position root, int clock) {
    auto result = visit(root);
    check(stream.peek() == EOF && !stream.bad(), "trailing or invalid data");
    check(clock >= 0 && (coinductive || clock <= 99 - result.quiet),
          "root clock");
    for (auto p : ep) {
      Position q = p;
      q.ep = -1;
      auto target = identity(q);
      if (states.contains(target)) {
        std::unordered_set<std::string> seen;
        noRepeat(p, target, seen);
      }
    }
    return result;
  }
};
} // namespace cert
int main()try{
 using namespace cert;
 std::string row;
 std::ifstream paths("paths");
 std::cout<<"path,bound,expanded,states,choices,plies,quiet,frontier\n";
 while(std::getline(paths,row)){
 auto p=parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1");
 std::string key;int clock=0;
 auto step=[&](std::string u){auto l=legal(p);int i=0;while(i<l.count && code(l.items[i])!=u)++i;
 check(i<l.count,"illegal history");auto m=l.items[i];if(zero(p,m))history.clear();else{auto norm=p;norm.ep=-1;history.insert(identity(norm));}clock=zero(p,m)?0:clock+1;p=play(p,m);};
 std::istringstream start("c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6 e8d8");
 for(std::string u;start>>u;)step(u);
 check(identity(p)==identity(parse("3k1b1r/3nnppp/P3p3/8/1P6/8/R2KPPPP/2B2BNR w - - 1 12")),"root");
 std::istringstream path(row);
 std::string side;path>>side;
 for(std::string u;path>>u;){step(u);key+=u;}
 check(clock<100,"history clock");
 check(side=="white"||side=="black","target");target=side=="black";partial=true;coinductive=false;requireWin=true;
 std::ifstream input("streams/"+key+".cut");check(bool(input),"missing file");
 Replay r{input};auto st=r.verify(p,clock);std::string digits;
 for(auto n=st.size;n;n/=10) digits.insert(digits.begin(),char('0'+n%10));
 std::cout<<key<<','<<side<<','<<digits<<','<<r.states.size()<<','<<r.choices<<','<<st.height<<','<<r.maxQuiet<<','<<r.frontier.size()<<'\n';
 }
 check(paths.eof(),"paths");
}catch(std::exception&e){std::cerr<<e.what()<<'\n';return 1;}
