#define F5_LIBRARY
#include "finish/replay.cpp"
using namespace cert;
int direct=0,sub=0,cuts=0;

Position follow(Position p, std::string u){
  auto l=legal(p);
  for(int i=0;i<l.count;i++)if(code(l.items[i])==u)return play(p,l.items[i]);
  throw std::runtime_error("illegal move "+u);
}
void cover(Position p, std::string path){
  auto moves=legal(p);
  check(p.side==1 && moves.count==(path.empty()?19:20),"wrong parent");
  for(int i=0;i<moves.count;i++){
    auto m=moves.items[i];
    auto k=path+code(m);
    auto q=play(p,m);
    if(k=="f5f4"){
      cover(follow(q,"a7a8k"),k+"a7a8k");
      continue;
    }
    partial=k=="f5f4a7a8kf4f3" || k=="f5f4a7a8kd7f6";
    std::string file=partial?"streams/a6a7"+k+".cut":"dags/"+k+".dag";
    std::ifstream input(file);
    check(bool(input),"missing proof");
    prefix=zero(p,m)?"":identity(p);
    Replay r{input};
    auto stats=r.verify(q,zero(p,m)?0:1);
    check(partial || r.frontier.empty(),"unexpected table leaf");
    if(partial)++cuts;
    else if(path.empty())++direct;
    else ++sub;
    std::cout<<k<<","<<r.states.size()<<","<<r.frontier.size()<<"\n";
  }
}
int main(){
  auto p=parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1");
  std::istringstream opening("c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6 f7f5 a6a7");
  for(std::string u;opening>>u;)p=follow(p,u);
  target=0;requireWin=true;coinductive=false;
  cover(p,"");
  check(direct==18 && sub==18 && cuts==2,"incomplete");
}
