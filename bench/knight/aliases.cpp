// Equal-depth board transpositions may suggest a continuation. The final
// independent replay must still resolve all clock and repetition issues.
#define main paths_reference
#include "../hard-search/paths.cpp"
#undef main
#include <sstream>
int main() try {
  auto root=parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1");
  std::map<std::pair<int,std::string>,std::set<std::string>> groups;
  std::string line;
  while(std::getline(std::cin,line)) {
    std::istringstream s(line);
    auto p=root;int depth=0;
    std::string prefix, word;
    while(s>>word) {
      if(depth++) prefix+=' ';
      prefix+=word;
      p=play(p,parseMove(p,word));
      if(depth>21) groups[{depth,fen(p,0,1)}].insert(prefix);
    }
  }
  std::set<std::pair<std::string,std::string>> first;
  for(auto &[key,g]:groups) {
    if(g.size()<2) continue;
    for(auto &x:g) for(auto &y:g) if(x!=y) {
      auto n=x.rfind(' ');
      if(n==y.rfind(' ') && x.substr(n)==y.substr(n) &&
         first.contains({x.substr(0,n),y.substr(0,n)})) continue;
      first.emplace(x,y);
      std::cout<<x<<'\t'<<y<<'\n';
    }
  }
  return 0;
} catch(const std::exception &e) {
  std::cerr<<e.what()<<'\n';
  return 1;
}
