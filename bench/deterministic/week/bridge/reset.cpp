// Search only as far as the next irreversible move, using WDL to propose
// winning exits. Then recursively discharge every exit. The final DAG has
// no tablebase references and has to pass two independent verifiers.
#define ANTICHESS_BITS_LIBRARY
#include "../shortcut/bits.cpp"
#include "wdl_filter.hpp"
#include <chrono>
#include <filesystem>
#include <fstream>
#include <unordered_map>
using namespace std;
using namespace anti;
namespace {
struct Stop {int line;};
struct Plan {
    unsigned char good=255,failed=0;
    int label=0;
    Move chosen{};
};
uint64_t identify(const Board& b){
    uint64_t v=((b.ep+1)<<1)|b.turn;
    for(int p=1;p<=6;++p)for(Bits x=b.pieces[p];x;x&=x-1){
        int i=low(x);
        v=(v<<10)|(p<<7)|((b.side[1]&bit(i))?64:0)|i;
    }
    return v;
}
struct Search {
    unordered_map<uint64_t,Plan> plans;
    unordered_map<uint64_t,bool> marked;
    uint64_t steps=0,budget=0;
    size_t choices=0;
    ofstream out;
    bool possible(const Board& b,Plan& p) {
        if (!b.side[b.turn^1])return !b.turn;
        if (!b.side[b.turn])return b.turn;
        if (!p.label){
            if(++steps>budget)throw Stop{__LINE__};
            p.label=wdl_filter::query(b);
        }
        return p.label==(b.turn?1:-1);
    }
    // Prove a bounded route to a reset or terminal. Only completed ranks
    // are reusable. Traversal depth decreases even on reversible cycles.
    int bound(const Board& b,int depth){
        auto &p=plans[identify(b)];
        if (p.good<=depth)return p.good;
        if (p.failed && depth<=p.failed)return 255;
        if (!possible(b,p))return 255;
        MoveBuffer<MaxMoves> list;
        expand(b,tables,list);
        if(list.count<=0)return (list.count==0)==bool(b.turn)?0:255;
        if(!depth)return 255;
        if(++steps>budget)throw Stop{__LINE__};
        int worst=0;
        for(int i=0;i<list.count;++i){
            Move m=list.moves[i];
            Board next=b.after(m);
            bool reset=(b.pieces[Pawn]&bit(m.from)) || (b.side[b.turn^1]&bit(m.to));
            int n=reset ? (possible(next,plans[identify(next)])?0:255) : bound(next,depth-1);
            if (b.turn) {
                if(n>=depth)continue;
                // A shorter rank may have been installed by a smaller
                // depth on this same stack. Never replace it by a cycle.
                if(p.good<=n+1)return p.good;
                p.chosen=m;
                return p.good=n+1;
            }
            if(n>=depth){p.failed=depth;return 255;}
            worst=max(worst,n+1);
        }
        if(!b.turn)return p.good=std::min<int>(p.good,worst);
        p.failed=depth;
        return 255;
    }
    void write(const Board& b,unsigned depth=0){
        if(depth>512)throw Stop{__LINE__};
        auto key=identify(b);
        auto [it,fresh]=marked.emplace(key,false);
        if(!fresh){
            if(!it->second)throw Stop{__LINE__};
            return;
        }
        MoveBuffer<MaxMoves> list;
        expand(b,tables,list);
        if(list.count<=0){
            if((list.count==0)!=bool(b.turn))throw Stop{__LINE__};
        }else if (b.turn){
            auto& p=plans[key];
            if (!possible(b,p))throw Stop{__LINE__};
            for(int d=1;p.good==255 && d<=99;++d)bound(b,d);
            if(p.good==255)throw Stop{__LINE__};
            ++choices;
            out<<uci(p.chosen)<<'\n';
            write(b.after(p.chosen),depth+1);
        }else{
            sort(list.moves,list.moves+list.count,[](Move a,Move b){return uci(a)<uci(b);});
            for(int j=0;j<list.count;++j)write(b.after(list.moves[j]),depth+1);
        }
        marked.at(key)=true;
    }
};
}
int main(int argc,char **argv)try{
    if(argc!=3)throw runtime_error("reset BUDGET FRESH_OUTPUT_DIR < histories");
    require(filesystem::create_directory(argv[2]));
    auto limit=stoull(argv[1]);
    require(limit>0 && getenv("WDL") && load_tables()>0);
    Search s;
    string k;
    set<string> seen;
    while(cin>>k){
        require(seen.insert(k).second);
        Audit a{{},{}};
        auto root=a.start(k);
        require(__builtin_popcountll(root.board.side[0]|root.board.side[1])<=5);
        auto then=chrono::steady_clock::now();
        auto base=s.steps;
        s.budget=base+limit;
        s.marked.clear();s.choices=0;
        auto file=filesystem::path(argv[2])/(to_string(seen.size())+".dag");
        s.out.open(file);
        bool ok=true;
        try{s.write(root.board);}
        catch(const Stop& e){cerr<<seen.size()<<" failed at "<<e.line<<"\n";ok=false;}
        s.out.close();
        require(bool(s.out));
        if(!ok)filesystem::remove(file);
        auto us=chrono::duration_cast<chrono::microseconds>(chrono::steady_clock::now()-then).count();
        cout<<k<<'\t'<<ok<<'\t'<<s.steps-base<<'\t'<<s.plans.size()<<'\t'
            <<s.marked.size()<<'\t'<<s.choices<<'\t'<<us<<endl;
        if(s.plans.size()>5000000)s.plans.clear();
    }
    require(cin.eof() && !seen.empty() && cout.flush());
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
