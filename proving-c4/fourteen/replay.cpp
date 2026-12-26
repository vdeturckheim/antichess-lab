#include "../rc1/h4/strategy.hpp"
#include "../rc1/path.hpp"

void verify(const Path& p, std::string name, int side) {
  target=side;
  partial=requireWin=true;
  coinductive=false;
  std::ifstream input("streams/"+name+".cut");
  check(bool(input),"missing stream");
  Replay r{input};
  auto s=r.verify(p.pos,p.clock);
  check(s.size<=std::numeric_limits<uint64_t>::max(),"large tree");
  std::cout<<name<<','<<(target?"black":"white")<<','<<code(s.choice)<<','
           <<uint64_t(s.size)<<','<<r.states.size()<<','<<r.frontier.size()<<','
           <<s.height<<','<<r.maxQuiet<<'\n';
}

int main() try {
  Path p{parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1")};
  p.follow("c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5a2 a1a2 f8c5 "
           "c2h7 c5f2 h7g7 f2e1 g7h8 e1d2 h8g8 d2c1 g8e8 c1b2 a2b2 a7a5 e8e6");
  auto b=p;
  b.advance("c8e6",2);
  std::cout<<"path,winner,first,tree,states,entries,plies,quiet\n";
  verify(b,"bxe6",0);
  p.advance("f7e6",2);
  auto list=legal(p.pos);
  check(list.count==15,"move 14");
  for(int i=0;i<list.count;i++){
    auto m=code(list.items[i]);
    if(m=="b2d2"||m=="b2b4"||m=="b2a2"||m=="e2e3"||m=="e2e4")continue;
    auto q=p;
    q.advance(m);
    verify(q,m,1);
  }
  p.advance("e2e4");
  list=legal(p.pos);
  check(list.count==12,"reply count");
  for(int i=0;i<list.count;i++){
    auto m=code(list.items[i]);
    if(m=="a5a4")continue;
    auto q=p;
    q.advance(m);
    verify(q,"e2e4"+m,0);
  }
} catch(const std::exception& e){
  std::cerr<<e.what()<<'\n';return 1;
}
