// Reconstruct both refuted lines from the initial board, including history.
#define main original_checker
#include "../../tests/replay.cpp"
#undef main
#include <fstream>
int main() {
  using namespace anti;
  const std::string common="c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6 g7g6 e2e4 ";
  for(auto [name,line]:std::vector<std::pair<std::string,std::string>>{
      {"rook","d7c5 b4c5 e7d5 e4d5 f8c5 d5e6 c5f2 e6f7 f2g1 f7e8q h8e8"},
      {"king","e7d5 e4d5 f8b4 d5e6 b4d2 e6d7 e8d7"}}) {
    auto p=parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1");
    std::vector<Position> history;
    std::istringstream seq(common+line);
    int clock=0;
    for(std::string u; seq>>u;){
      auto l=legal(p);int i=0;
      while(i<l.count && Replay::uci(l.items[i])!=u)++i;
      if(i==l.count)throw std::runtime_error("illegal approach");
      auto m=l.items[i];history.push_back(p);
      clock=(kind(p.squares[m.from])==Pawn||p.squares[m.to])?0:clock+1;
      p=play(p,m);
    }
    std::ifstream file(name+".json");std::string s;
    if(!getline(file,s)||file.peek()!=EOF||p.side)throw std::runtime_error("invalid input");
    Replay r{s,history};
    if(r.check(p,clock)||!r.json.empty())throw std::runtime_error("expected White loss");
    std::cout<<name<<" White loss "<<r.nodes<<" nodes\n";
  }
}
