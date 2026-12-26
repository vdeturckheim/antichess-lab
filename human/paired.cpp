// Seek a single memorized White script that works against two defenses.
#include "../src/fen.hpp"
#include <algorithm>
#include <iostream>
#include <vector>
using namespace anti;
std::string uci(Move m) {
  std::string s{char('a'+m.from%8), char('1'+m.from/8),
                char('a'+m.to%8), char('1'+m.to/8)};
  if(m.promotion) s += " pnbrqk"[m.promotion];
  return s;
}
size_t expanded = 0;
std::vector<std::string> path;
bool solve(Position a, Position b, int n) {
  if (!n) return true;
  if (++expanded > 10000000) return false;
  auto x=legal(a), y=legal(b);
  for(int i=0;i<x.count;i++) {
    Move m=x.items[i];
    int j=0;
    while(j<y.count && uci(y.items[j])!=uci(m)) ++j;
    if(j==y.count) continue;
    auto c=play(a,m), d=play(b,m);
    auto u=legal(c), v=legal(d);
    if(u.count!=1 || v.count!=1) continue;
    auto r=u.items[0], s=v.items[0];
    if(uci(r)!=uci(s)) continue;
    if(!c.squares[r.to] || !d.squares[s.to]) continue;
    path.push_back(uci(m)+" "+uci(r)+" "+uci(s));
    if(solve(play(c,r),play(d,s),n-1)) return true;
    path.pop_back();
  }
  return false;
}
int main(){
  std::string a,b;
  std::getline(std::cin,a);
  std::getline(std::cin,b);
  bool ok=solve(parse(a),parse(b),16);
  std::cerr<<expanded<<" positions\n";
  for(auto &p:path) std::cout<<p<<'\n';
  return !ok;
}
