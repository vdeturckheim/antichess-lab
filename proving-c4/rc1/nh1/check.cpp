#define CERT_LIBRARY
#define CERT_WIDE
#define CERT_EXACT_QUIET
#include "../../../bench/hard-search/check-dag.cpp"
#include "../path.hpp"
#include <map>

static std::vector<std::string> replies(const Path &p) {
  auto moves=legal(p.pos);
  check(!p.pos.side && moves.count,"White to move");
  std::vector<std::string> result;
  for(int i=0;i<moves.count;i++) result.push_back(code(moves.items[i]));
  return result;
}

int main(int argc,char **argv) try {
  check(argc==2,"stream directory");
  std::ifstream manifest("../proofs.list");
  std::map<std::string,std::string> proved;
  std::string line;
  while(std::getline(manifest,line)) {    auto split=line.find(' ');    proved.emplace(line.substr(split+1),line.substr(0,split));  }
  const std::string prefix="c8d7 c1e2 a8c8 e2g3 c8f8 g3h1 d7b5";
  Path start{parse("r1b5/8/np2p3/8/4P3/8/6PP/2N5 b - - 0 20")};
  std::unordered_set<std::string> history;
  std::istringstream moves(prefix);
  for (std::string u; moves>>u;) {
    check(history.insert(identity(start.pos)).second,"repeated prefix");
    start.advance(u);
  }
  check(history.insert(identity(start.pos)).second,"repeated prefix");
  int earlier=0;
  std::map<std::string,int> counts;
  for(auto u:replies(start)) {
    if(u!="h1f2") {
      check(proved.contains(prefix+" "+u),"missing move 24 proof");
      if(u=="h1g3") {
        auto child=start;
        child.advance(u);
        std::ifstream file("../"+proved.at(prefix+" "+u));
        check(bool(file),"knight proof");
        Replay r{file};
        r.verify(child.pos,child.clock);
        for(const auto &key:history) check(!r.states.contains(key),"prefix return");
      }
      ++earlier;
      continue;
    }
    auto p=start;
    p.follow("h1f2 f8f2");
    for(auto v:replies(p)) {
      if(proved.contains(prefix+" h1f2 f8f2 "+v)) {
        ++earlier;
        continue;
      }
      auto q=p;
      q.follow(v+" f2g2");
      for(auto w:replies(q)) {
        auto r=q;
        r.advance(w);
        std::string rook=w=="h4h5"?"g2g6":r.pos.squares[3*8+7]?"g2g5":"g2g4";
        r.advance(rook);
        auto forced=replies(r);
        check(forced.size()==1,"rook capture");
        r.advance(forced.front());
        check(!r.clock && r.pos.side,"clock");
        const std::map<std::string,std::string> leaves{
          {"g4","8/8/np2p3/1b2P3/6P1/8/8/8 b - - 0 27"},
          {"g5","8/8/np2p3/1b2P1P1/8/8/8/8 b - - 0 27"},
          {"e4g5","8/8/np2p3/1b4P1/4P3/8/8/8 b - - 0 27"},
          {"e4g6","8/8/np2p1P1/1b6/4P3/8/8/8 b - - 0 27"}};
        std::string name;
        for(auto &[label,fen]:leaves)
          if(identity(r.pos)==identity(parse(fen))) name=label;
        check(!name.empty(),"unknown leaf");
        if(++counts[name]>1 || name=="g4" || name=="g5") continue;
        std::ifstream in(std::string(argv[1])+"/"+name+".dag");
        check(bool(in),"strategy");
        Replay replay{in};
        auto stats=replay.verify(r.pos,0);
        std::cout<<name<<','<<replay.states.size()<<','<<replay.choices<<','
                 <<stats.height<<','<<replay.maxQuiet<<'\n';
      }
    }
  }
  check(earlier==8 && counts["g4"]==2 && counts["g5"]==2 &&
        counts["e4g5"]==1 && counts["e4g6"]==1,"coverage");
} catch(const std::exception &e) {
  std::cerr<<e.what()<<'\n';
  return 1;
}
