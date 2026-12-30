// Cut a verified strategy at the two permitted captures. Both resulting
// strategies are checked again, separately, before the proof is reassembled.
#define REPLAY_SUBTREE
#define OVERLAP_HISTORY
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <map>
using namespace std;
namespace {
const string root="xc2c4b7b5c4b5d7d6a2a3";
map<string,string> children;
string boardKey(const Position& b) {return fen(b,0,1);}
void save(const Position& b,string_view tree,int,const vector<Position>& path,bool won){
    if(path.size()!=7)return;
    auto it=children.find(boardKey(b));
    if(!won||it==children.end())throw runtime_error("unexpected subtree");
    cout<<it->second<<'\t'<<tree<<'\n';
    children.erase(it);
}
}
int main() try{
    for(auto capture:{"g1h3","g2h3"}){
        auto k=root+"c8h3"+capture;
        Replay r{{},{}};
        auto b=follow(k,r);
        children.emplace(boardKey(b.board),k);
    }
    string line;
    if(!getline(cin,line)||cin.peek()!=EOF||!line.starts_with(root+"\t"))
        throw runtime_error("wrong input");
    Replay r{string_view(line).substr(root.size()+1),{}};
    auto s=follow(root,r);
    r.inspect=save;
    if(!r.check(s.board,s.clock)||!r.json.empty()||!children.empty()||!cout.flush())
        throw runtime_error("incomplete coverage");
}catch(const exception& e){
    cerr<<e.what()<<'\n';return 1;
}
