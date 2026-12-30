// Enumerate the complete proof obligations for a White non-loss.
// Run twice, once with each independent implementation of the rules.
#ifdef USE_BITS
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#else
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#endif
#include <map>
#include <set>
#include <string>
#include <vector>
using namespace std;

void insist(bool ok) {
    if(!ok) throw runtime_error("invalid path or incomplete decision");
}

set<string> moves(const string& history, bool black) {
    set<string> out;
#ifdef USE_BITS
    Audit a{{},{}};
    auto s=a.start(history);
    insist(s.board.turn==black && s.board.side[0] && s.board.side[1]);
    for(auto m:s.moves()) insist(out.insert(uci(m)).second);
#else
    Replay r{{},{}};
    auto s=follow(history,r);
    insist(s.board.side==black);
    bool other=false;
    for(auto p:s.board.squares)if(p && color(p)!=black)other=true;
    insist(other);
    auto v=legal(s.board);
    for(int i=0;i<v.count;++i)insist(out.insert(Replay::uci(v.items[i])).second);
#endif
    insist(!out.empty());
    return out;
}

int main() try {
    string base="xc2c4b7b5c4b5d7d6b5b6c7b6g2g4c8g4f2f3g4f3g1f3g7g5f3g5";
    map<string,set<string>> edges;
    map<string,string> leaves;
    set<string> roots;
    for(string sq:{"c7","c8"}) {
        auto start=base+"d8"+sq;
        roots.insert(start);
        auto entry=start+"g5h7h8h7b1a3";
        for(auto take:{sq+"c1a1c1h7h2h1h2","h7h2h1h2"+sq+"c1a1c1"}) {
            auto path=entry+take+
                "b8c6c1c6a8d8c6b6a7b6e2e3b6b5a3b5d8b8b5d6b8b2d6f7b2d2"
                "h2d2e8f7a2a3f7e6e1f2e6d6d2d6e7d6d1d6f8d6";
            insist(path.size()==177 && !moves(path,false).empty());
            for(size_t i=start.size();i<path.size();i+=4)
                edges[path.substr(0,i)].insert(path.substr(i,4));
            insist(leaves.emplace(path,"safety").second);
        }
    }
    for(auto& [k,chosen]:edges) {
        bool black=k.size()%8==5;
        auto legal=moves(k,black);
        for(auto& m:chosen)insist(legal.contains(m));
        if(!black) {
            insist(chosen.size()==1);
            continue;
        }
        for(auto& m:legal)if(!chosen.contains(m)){
            string type="tree";
            if(k.size()==157 && (m=="e6d5" || m=="e6f7"))type=m.substr(2);
            insist(leaves.emplace(k+m,type).second);
        }
    }
    for(auto& k:roots) cout<<"root\t"<<k<<'\n';
    for(auto& [k,kind]:leaves)cout<<kind<<'\t'<<k<<'\n';
    insist(bool(cout.flush()));
} catch(const exception& e) {
    cerr<<e.what()<<'\n';
    return 1;
}
