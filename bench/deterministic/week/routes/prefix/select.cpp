// Choose a fixed holdout before examining either solver's output.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <algorithm>
#include <map>
#include <tuple>
#include <vector>
#include <cstdint>
using namespace std;
struct Item {
    string key;
    int clock, immediate;
    uint64_t rank;
};
uint64_t order(string_view text) {
    uint64_t x=14695981039346656037ULL;
    for (unsigned char c:text) x=(x^c)*1099511628211ULL;
    return x;
}
int main() {
    map<string,Item> distinct;
    string k;
    while (cin>>k) {
        Replay r{{},{}};
        auto s=follow(k,r);
        const auto& b=s.board;
        if (!b.side || k.size()<=41 || !k.starts_with("xc2c4") || k.find("d1c2")!=string::npos) continue;
        auto moves=legal(b);
        if (!moves.count) continue;
        int returns=0;
        for (int j=0; j<moves.count; ++j) {
            const auto t=play(b,moves.items[j]);
            for (const auto& old:r.path) if(t.side==old.side && t.ep==old.ep &&
                    equal(t.squares,t.squares+64,old.squares)) {
                ++returns;
                break;
            }
        }
        string board(reinterpret_cast<const char*>(b.squares),64);
        board+=char(b.ep);
        auto &it=distinct[board];
        if (it.key.empty() || s.clock>it.clock || (s.clock==it.clock && k<it.key))
            it={k,s.clock,returns,order(k)};
    }
    vector<Item> a;
    for(auto& [board,v]:distinct) a.push_back(v);
    sort(a.begin(),a.end(),[](auto& l,auto& r){return tie(l.rank,l.key)<tie(r.rank,r.key);});
    unsigned n[3]={}, id=0;
    for(const auto& i:a){
        if(i.clock<3 && ++n[i.clock]>64)continue;
        cout<<++id<<'\t'<<i.clock<<'\t'<<i.immediate<<'\t'<<i.key<<'\n';
    }
}
