#include "../rc1/h4/strategy.hpp"
#include "../rc1/path.hpp"
#include <set>

void alternatives(Path p, std::string choice,
                  std::initializer_list<std::pair<std::string,std::string>> others) {
  auto moves=legal(p.pos);
  check(p.pos.side && moves.count==1+others.size(),"Black reply count");
  std::set<std::string> expected{choice};
  for(auto [m,file]:others) {
    auto q=p;
    q.advance(m);
    check(expected.insert(m).second,"duplicate move");
    std::ifstream in(file);
    check(bool(in),"missing archived proof");
    target=0; partial=coinductive=requireWin=false;
    Replay r{in};
    auto stats=r.verify(q.pos,q.clock);
    std::cout<<m<<","<<r.states.size()<<","<<stats.height<<'\n';
  }
  p.advance(choice);
}
int main() try {
  Path p{parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1")};
  p.follow("c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5a2 a1a2");
  p.advance("f8c5",28);
  p.advance("c2h7");
  alternatives(p,"c5f2",{{"h8h7","b11/5.dag"}});
  p.follow("c5f2 h7g7");
  alternatives(p,"f2e1",{{"f2g1","b11/2.dag"},{"h8h2","b11/3.dag"}});
  p.follow("f2e1 g7h8");
  p.advance("e1d2",1);
  p.advance("h8g8");
  p.advance("d2c1",1);
  p.advance("g8e8");
  p.advance("c1b2",1);
  p.advance("a2b2");
  p.advance("a7a5",13);
  p.advance("e8e6");
  p.advance("f7e6",2);
  p.advance("e2e4");
  p.advance("a5a4",12);
  p.advance("e4e5",20);
  check(!p.clock && p.pos.side,"15.e5 clock");
} catch(const std::exception& e) {
  std::cerr<<e.what()<<'\n';return 1;
}
