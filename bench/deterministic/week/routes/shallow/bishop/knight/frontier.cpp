// Reuse search work under a partial White strategy. Successful subgraphs
// become pilot paths. Every unresolved White turn remains an explicit task.
// Only an independent full-prefix replay can establish a game outcome.
#include "pilot-source.inc"

using namespace std;
namespace {
struct Frontier {
    Compact &engine;
    ofstream gaps;
    unsigned height;
    size_t found=0, missing=0;
    void gap(const string& k) {
        gaps << k << '\n';
        ++missing;
    }
    void visit(U i, const Position& b, const string& k, unsigned depth=0) {
        if (engine.tree[i].pending == Compact::ref) i=engine.tree[i].first;
        auto& n=engine.tree[i];
        bool mine=unsigned(b.side)==engine.target;
        if (!n.excluded() && (mine ? n.pn==0 : n.dn==0)) {
            Extract plan{engine};
            plan.graph(i,b);
            plan.reduce();
            plan.write(0,b,k);
            ++found;
            return;
        }
        if (depth>=height || n.solved() || !n.first) return gap(k);
        if (mine) {
            U best=0;
            for(U j=n.first;j;j=engine.tree[j].next) {
                auto& c=engine.tree[j];
                if (!depth) cerr << uci(c.get()) << ' ' << c.pn << ' ' << c.dn << '\n';
                if(c.excluded() || c.dn==infinity)continue;
                if(!best || uint64_t(c.pn+1)*(engine.tree[best].dn+1)>
                           uint64_t(c.dn+1)*(engine.tree[best].pn+1)) best=j;
            }
            if(!best)return gap(k);
            Move m=engine.tree[best].get();
            visit(best,play(b,m),k+uci(m),depth+1);
            return;
        }
        auto ms=legal(b);
        for(int a=0;a<ms.count;++a) {
            auto m=ms.items[a];
            U j=n.first;
            while(j && !same(m,engine.tree[j].get()))j=engine.tree[j].next;
            if(j)visit(j,play(b,m),k+uci(m),depth+1);
            else gap(k+uci(m));
        }
    }
};
}
int main(int argc,char **argv)try {
    if (argc!=8)throw runtime_error("usage: frontier HISTORY PIECES SLOTS PROFILE SCALE HEIGHT GAPS");
    string key=argv[1];
    pilot_limit=number(argv[2],3,6);
    U cap=number(argv[3],1,250000000), prof=number(argv[4],0,16),
      scale=number(argv[5],0,32), height=number(argv[6],1,10);
    if (!getenv("WDL") || setenv("WDL_PIECES","6",1))throw runtime_error("WDL setup failed");
    Replay hist{{},{}};
    auto b=follow(key,hist);
    Board root(b.board);
    if (root.turn!=0)throw runtime_error("expected White to move");
    Compact s(cap,22,scale,0);
    s.target=0;s.cutoff=90;s.profile=prof;s.filterBishops=true;
    s.visit(1,root,infinity,infinity,0);
    Frontier out{s,ofstream(argv[7]),height};
    out.visit(1,b.board,key);
    if(!out.gaps.flush() || !cout.flush())throw runtime_error("write failure");
    cerr<<"total "<<s.tree[1].pn<<' '<<s.tree[1].dn<<' '<<s.expanded<<' '<<s.used<<' '<<out.found<<' '<<out.missing<<'\n';
    return 0;
} catch (const exception& e) {
    cerr<<e.what()<<'\n';
    return 1;
}
