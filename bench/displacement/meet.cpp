// Find independent White choices leading to a shared compulsory sequence.
// A match is a scheduling opportunity only. It is never a proof.
#define MERGE_LIBRARY
#include "../frontier/merge.cpp"
#include <map>
#include <set>
using namespace std;

int main() try {
  // Record one route per distinct source, even if many White moves converge.
  map<pair<string,int>,map<string,string>> routes;
  map<string,string> ids;
  string line;
  while(getline(cin,line)) {
    istringstream fields(line);
    string id,s;
    int clock;
    require(bool(fields>>id>>s>>s>>s>>s>>clock) && clock>=0);
    auto tab=line.find('\t');
    require(tab!=string::npos);
    auto root=parse(line.substr(tab+1));
    require(!root.side);
    auto source=key(root)+to_string(clock);
    if(!ids.emplace(source,id).second) continue;
    auto moves=legal(root);
    for(int i=0;i<moves.count;i++) {
      Position p=root;
      int quiet=clock;
      Move m=moves.items[i];
      set<string> seen{key(root)};
      string path;
      for(int step=0;step<64;++step) {
        quiet=(kind(p.squares[m.from])==Pawn || p.squares[m.to])?0:quiet+1;
        path+=uci(m)+" ";
        p=play(p,m);
        if(quiet>=100 || !seen.insert(key(p)).second) break;
        bool enemy=false;
        for(auto pc:p.squares) if(pc && color(pc)!=p.side) enemy=true;
        auto next=legal(p);
        if(!enemy || !next.count) break;
        if(next.count==1) {m=next.items[0]; continue;}
        // We want a forced opponent response, not an arbitrary principal line.
        if(step>0) routes[{key(p),quiet}].try_emplace(source,path);
        break;
      }
    }
  }
  int group=0;
  for(auto &[target,starts]:routes) {
    if(starts.size()<2)continue;
    ++group;
    for(auto &[src,path]:starts)
      cout<<group<<'\t'<<starts.size()<<'\t'<<ids.at(src)<<'\t'
          <<path.substr(0,path.size()-1)<<'\n';
  }
} catch(exception &e) {
  cerr<<e.what()<<'\n';
  return 1;
}
