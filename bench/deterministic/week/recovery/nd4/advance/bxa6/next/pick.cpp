// Propose a White policy from a failed Black proof attempt.
// No skipped node is counted as a result by this extractor.
#define SPLIT_LIBRARY
#include "shared.cpp"
#include <queue>
#include <set>
using namespace std;
namespace {
struct Task {Position p; U id;};
}
int main(int argc,char**argv) try {
    if(argc!=2)throw runtime_error("usage: pick HISTORY");
    Replay r{{},{}};
    Position initial=follow(argv[1],r).board;
    Compact s(4900000,22,0,0);
    s.cutoff=90;
    s.profile=14;
    s.target=1;
    s.filterBishops=true;
    s.visit(1,Board(initial),infinity,infinity,0);
    cerr<<"expanded "<<s.expanded<<" used "<<s.used<<" reused "<<s.reused<<"\n";
    if(!initial.side || s.tree[1].dn)return 1;
    queue<Task> q;
    set<string> seen;
    q.push({initial,1});
    while(!q.empty()){
        auto [b,n]=q.front();q.pop();
        static_assert(sizeof b==66);
        if(!seen.emplace(reinterpret_cast<const char*>(&b),sizeof b).second)continue;
        auto mov=legal(b);
        if(!mov.count){cout.put(253);continue;}
        if(s.tree[n].pending==Compact::ref)n=s.tree[n].first;
        if(!s.tree[n].first){
            if(!s.strandedBishop(Board(b)))throw runtime_error("unresolved leaf");
            cout.put(255);continue;
        }
        U choice=0;
        for(U i=s.tree[n].first;i;i=s.tree[i].next){
            if(!b.side && !s.tree[i].dn && (!choice||!s.tree[i].excluded()))choice=i;
        }
        vector<pair<string,U>> edges;
        for(U i=s.tree[n].first;i;i=s.tree[i].next)
            edges.push_back({uci(s.tree[i].get()),i});
        sort(edges.begin(),edges.end());
        if(b.side){
            cout.put(254);
            for(auto [code,i]:edges)q.push({play(b,s.tree[i].get()),i});
        }else{
            if(!choice)throw runtime_error("missing White move");
            auto m=s.tree[choice].get();
            U index=0;
            for(int i=0;i<mov.count;++i)index+=Replay::uci(mov.items[i])<uci(m);
            cout.put(int(index));
            q.push({play(b,m),choice});
        }
    }
    return !cout.flush();
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
