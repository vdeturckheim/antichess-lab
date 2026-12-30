// Search only as far as the next irreversible move, using WDL to propose
// winning exits. Then recursively discharge every exit. The final DAG has
// no tablebase references and has to pass two independent verifiers.
#define ANTICHESS_BITS_LIBRARY
#include "../../../shortcut/bits.cpp"
#include "../../../bridge/wdl_filter.hpp"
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
using Key=__uint128_t;
struct Hash {
    size_t operator()(Key k)const{return uint64_t(k) ^ (uint64_t(k>>64)*0x9e3779b97f4a7c15ULL);}
};
Key identify(const Board& b){
    Key v=256+((b.ep+1)<<1)+b.turn;
    for(int p=1;p<=6;++p)for(Bits x=b.pieces[p];x;x&=x-1){
        int i=low(x);
        v=(v<<10)|(p<<7)|((b.side[1]&bit(i))?64:0)|i;
    }
    return v;
}
extern "C" int measure(const uint8_t*,int,int);
int distanceToReset(const Board& b){
    uint8_t sq[64]{};
    for(int p=1;p<=6;++p)for(Bits x=b.pieces[p];x;x&=x-1){
        int i=low(x);
        sq[i]=p|(b.side[1]&bit(i)?8:0);
    }
    return measure(sq,b.turn,b.ep);
}
#ifdef PILOT_PACKED
template<class T> using GuideMap=StableTable<Key,T,Hash>;
#else
template<class T> using GuideMap=unordered_map<Key,T,Hash>;
#endif
struct Search {
    unsigned side=0;
    GuideMap<Plan> plans;
    GuideMap<bool> marked;
    uint64_t steps=0,budget=0;
    size_t choices=0;
    ofstream out;
#ifdef PILOT_DEFER
    // A partial traversal is a move proposal only. Reserve '?' for an
    // unresolved choice. A full candidate never contains this marker.
    bool collect=false;
    uint64_t deferred=0,blocked=0;
    int boundLimit=99;
    bool closesCycle(const Board &b,Move m){
        if(!collect || b.pieces[Pawn]&bit(m.from) || b.side[side^1]&bit(m.to))return false;
        auto active=[this](const Board& board){
            auto it=marked.find(identify(board));
            return it!=marked.end() && !it->second;
        };
        auto next=b.after(m);
        if(active(next))return true;
        MoveBuffer<MaxMoves> replies;
        expand(next,tables,replies);
        for(int i=0;i<replies.count;++i){
            auto n=replies.moves[i];
            if(!(next.pieces[Pawn]&bit(n.from)) && !(next.side[side]&bit(n.to)) &&
               active(next.after(n)))return true;
        }
        return false;
    }
    void defer(Key key) {
        out<<"?\n";
        ++deferred;
        marked.at(key)=true;
    }
#endif
    bool possible(const Board& b,Plan& p) {
        if (!b.side[b.turn^1])return b.turn!=side;
        if (!b.side[b.turn])return b.turn==side;
        if (!p.label){
            if(++steps>budget)throw Stop{__LINE__};
            p.label=wdl_filter::query(b);
        }
        return p.label==(b.turn==side?1:-1);
    }
    // A bounded proposal for when distance information is unavailable.
    // The complete traversal below still has to reject cyclic strategies.
    int bound(const Board& b,int depth){
        auto &p=plans[identify(b)];
        if (p.good<=depth)return p.good;
        if (p.failed && depth<=p.failed)return 255;
        if (!possible(b,p))return 255;
        MoveBuffer<MaxMoves> list;
        expand(b,tables,list);
        if(list.count<=0)return (list.count==0)==(b.turn==side)?0:255;
        if(!depth)return 255;
        if(++steps>budget)throw Stop{__LINE__};
        int worst=0;
        for(int i=0;i<list.count;++i){
            Move m=list.moves[i];
            Board next=b.after(m);
            bool reset=(b.pieces[Pawn]&bit(m.from)) || (b.side[b.turn^1]&bit(m.to));
            int n=reset ? (possible(next,plans[identify(next)])?0:255) : bound(next,depth-1);
            if (b.turn==side) {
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
        if(b.turn!=side)return p.good=std::min<int>(p.good,worst);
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
            if((list.count==0)!=(b.turn==side))throw Stop{__LINE__};
        }else if (b.turn==side){
            auto& p=plans[key];
            if (!possible(b,p)){
#ifdef PILOT_DEFER
                if(collect){defer(key);return;}
#endif
                cerr<<"unavailable or adverse WDL "<<p.label<<" depth "<<depth<<" ";
                for(int j=1;j<=6;j++)for(auto bits=b.pieces[j];bits;bits&=bits-1)
                    cerr<<(b.side[1]&bit(low(bits))?" pnbrqk":" PNBRQK")[j]<<low(bits)<<' ';
                cerr<<'\n';
                throw Stop{__LINE__};
            }
            // DTZ guides a proposed move. The checker receives no table values.
            if (p.good==255 && __builtin_popcountll(b.side[0]|b.side[1])>=2){
                int best=1000;
                // Take a guaranteed reduction in material before considering
                // a quiet pawn advance. The opponent must take if able.
                for(int i=0;i<list.count;++i){
                    Move m=list.moves[i];
                    Board c=b.after(m);
                    MoveBuffer<MaxMoves> opp;
                    expand(c,tables,opp);
                    if(opp.count<=0 || !(c.side[side]&bit(opp.moves[0].to)))continue;
                    if(possible(c,plans[identify(c)])){
                        best=2;
                        p.chosen=m;
                        break;
                    }
                }
                if(best>2)for(int i=0;i<list.count;++i){
                    Move m=list.moves[i];
                    Board c=b.after(m);
                    if(!possible(c,plans[identify(c)]))continue;
                    int cost=m.promotion?1+(m.promotion!=Knight):1;
                    if(!(b.pieces[Pawn]&bit(m.from)) && !(b.side[side^1]&bit(m.to))){
                        int d=distanceToReset(c);
                        if(d>=0)continue;
                        cost=1-d;
                    }
                    if(cost<best){
                        best=cost;
                        p.chosen=m;
                    }
                    if(best==1)break;
                }
                if(best<=100)p.good=best;
            }
#ifdef PILOT_DEFER
            for(int d=1;p.good==255 && d<=boundLimit;++d)bound(b,d);
            if(collect && p.good==255){defer(key);return;}
            if(closesCycle(b,p.chosen)){++blocked;defer(key);return;}
#else
            for(int d=1;p.good==255 && d<=99;++d)bound(b,d);
#endif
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
    if(argc!=4)throw runtime_error("guide BUDGET FRESH_OUTPUT_DIR white|black < histories");
    require(filesystem::create_directory(argv[2]));
    auto limit=stoull(argv[1]);
    require(limit>0 && getenv("WDL") && load_tables()>0);
    Search s;
    require(string_view(argv[3])=="white" || string_view(argv[3])=="black");
    s.side=string_view(argv[3])=="black";
    string k;
    set<string> seen;
    while(cin>>k){
        require(seen.insert(k).second);
        Audit a{{},{}};
        auto root=a.start(k);
        require(__builtin_popcountll(root.board.side[0]|root.board.side[1])<=6);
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
