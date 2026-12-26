// Use replayed leaf outcomes to select deeper searches. Never a proof:
// repetitions crossing the boundary must be checked on the full path.
#include "../../../src/fen.hpp"
#include <iostream>
#include <unordered_map>
#include <unordered_set>
#include <vector>
#include <fstream>
using namespace anti;
std::string square(int s) { return {char('a' + s % 8), char('1' + s / 8)}; }
std::string fen(const Position &p, int clock, int fullmove) {
  std::string out;
  for (int y = 7; y >= 0; --y) {
    int empty = 0;
    for (int x = 0; x < 8; ++x) {
      auto piece = p.squares[y * 8 + x];
      if (!piece) {
        ++empty;
        continue;
      }
      if (empty)
        out += char('0' + empty);
      empty = 0;
      out += " PNBRQK  pnbrqk"[piece];
    }
    if (empty)
      out += char('0' + empty);
    if (y)
      out += '/';
  }
  return out + (p.side ? " b - " : " w - ") + (p.ep < 0 ? "-" : square(p.ep)) +
         " " + std::to_string(clock) + " " + std::to_string(fullmove);
}
struct Task { std::string path, board; };
struct Result { char side; std::vector<Task> todo; };
std::unordered_map<std::string,char> found;
Result visit(Position p, int clock, int full, std::string key, int depth) {
  auto l = legal(p);
  bool enemy=false;
  for(auto pc:p.squares) if(pc && color(pc)!=p.side) enemy=true;
  char us=p.side?'B':'W', them=p.side?'W':'B';
  if(!enemy || !l.count) return {enemy?us:them,{}};
  if(!depth) {
    auto it=found.find(key);
    if(it!=found.end()) return {it->second,{}};
    return {'?',{{key,fen(p,clock,full)}}};
  }
  Result out{them,{}};
  for(int i=0;i<l.count;i++) {
    auto m=l.items[i];
    auto suffix=square(m.from)+square(m.to);
    if(m.promotion) suffix+=" pnbrqk"[m.promotion];
    auto child=visit(play(p,m),kind(p.squares[m.from])==Pawn || p.squares[m.to]?0:clock+1,
                     full+p.side,key+suffix,depth-1);
    if(child.side==us)return {us,{}};
    if(child.side=='?') {
      out.side='?';
      for(auto &t:child.todo)out.todo.push_back(std::move(t));
    }
  }
  return out;
}
int main(int argc,char **argv){
  if(argc!=3)return 1;
  std::ifstream root(argv[1]);
  std::string key,f,word;int clock,num,n;
  if(!std::getline(root,key,'\t')||!std::getline(root,f))return 2;
  std::istringstream fields(f);
  if(!(fields>>word>>word>>word>>word>>clock>>num))return 2;
  char winner;
  while(std::cin>>word>>winner>>n) {
    if(winner!='B'&&winner!='W')return 3;
    if(!found.emplace(word,winner).second && found.at(word)!=winner)return 4;
  }
  if(!std::cin.eof())return 5;
  auto r=visit(parse(f),clock,num,key,std::stoi(argv[2]));
  std::unordered_set<std::string> seen;
  for(auto &t:r.todo)if(seen.insert(t.board).second)std::cout<<t.path<<'\t'<<t.board<<'\n';
  std::cerr<<r.side<<','<<found.size()<<','<<r.todo.size()<<','<<seen.size()<<'\n';
}
