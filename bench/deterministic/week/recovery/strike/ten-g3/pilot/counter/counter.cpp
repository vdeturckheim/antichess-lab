// Mine an abandoned DFPN target for the other player's choices.
// The output is input to a proposal builder. It carries no game value.
#include <chrono>
static unsigned pilot_limit;
static constexpr bool policySeed=false;
#define SPLIT_LIBRARY
#include "shared.cpp"
#include "limits.hpp"
#include <unordered_set>
using namespace std;
namespace {
struct Candidate {
    Compact& s;
    unordered_set<string> seen;
    size_t leaves=0,excluded=0,simple=0,duplicates=0,actions=0;
    void emit(const string& key){ cout<<key<<'\n'; ++leaves; }
    void visit(U i,const Board& b,const string& key,unsigned depth=0){
        if(depth>512 || seen.size()>12000000)throw runtime_error("proposal limit");
        if(s.tree[i].pending==Compact::ref)i=s.tree[i].first;
        auto& n=s.tree[i];
        const bool choosing=unsigned(b.turn)!=s.target;
        if(!(choosing ? !n.pn : !n.dn))throw runtime_error("unexpected direction");
        // Key on the whole board. The first visit supplies suggested
        // choices. Later visits preserve their incoming edge in the file.
        if(!seen.emplace(reinterpret_cast<const char*>(&b),sizeof b).second){
            ++duplicates;
            emit(key);
            return;
        }
        if(!n.first){
            if(n.excluded())++excluded;else ++simple;
            emit(key);
            return;
        }
        if(choosing){
            U best=0;
            for(U j=n.first;j;j=s.tree[j].next){
                auto& child=s.tree[j];
                if(!child.dn&&(!best||(s.tree[best].excluded()&&!child.excluded())))best=j;
            }
            if(!best)throw runtime_error("missing choice");
            ++actions;
            auto m=s.tree[best].get();
            visit(best,b.after(m),key+uci(m),depth+1);
        }else {
            // A failure to account for all moves here is an extractor
            // error. The independent verifier later regenerates them all.
            MoveBuffer<MaxMoves> legal;
            expand(b,tables,legal);
            int count=0;
            for(U j=n.first;j;j=s.tree[j].next){
                auto m=s.tree[j].get();
                visit(j,b.after(m),key+uci(m),depth+1);
                ++count;
            }
            if(count!=legal.count)throw runtime_error("incomplete expansion");
        }
    }
};
}
int main(int argc,char**argv)try{
    if(argc!=6)throw runtime_error("usage: counter HISTORY PIECES SLOTS PROFILE SCALE");
    const string k=argv[1];
    auto side=pilotSide();
    pilot_limit=number(argv[2],3,6);
    auto cap=number(argv[3],1,250000000);
    auto profile=number(argv[4],0,16);
    auto scale=number(argv[5],0,32);
    auto maxProbe=getenv("PILOT_PRUNE");
    if(maxProbe)number(maxProbe,pilot_limit,6);
    if(!getenv("WDL") || setenv("WDL_PIECES",maxProbe?maxProbe:argv[2],1))
        throw runtime_error("missing WDL");
    Replay history{{},{}};
    auto initial=follow(k,history);
    Board root(initial.board);
    if(unsigned(root.turn)!=pilotTurn(side))throw runtime_error("side mismatch");
    Compact s(cap,22,scale,0);
    s.target=side;s.profile=profile;s.cutoff=90;s.filterBishops=true;
    s.visit(1,root,infinity,infinity,0);
    auto& n=s.tree[1];
    cerr<<n.pn<<'\t'<<n.dn<<'\t'<<s.expanded<<'\t'<<s.used<<'\t'<<s.reused
        <<'\t'<<wdl_filter::probes<<'\t'<<wdl_filter::known<<'\n';
    if((unsigned(root.turn)==side ? n.dn : n.pn)!=0)throw runtime_error("no counter proposal");
    Candidate c{s};
    c.visit(1,root,k);
    cerr<<"states "<<c.seen.size()<<" actions "<<c.actions<<" leaves "<<c.leaves
        <<" excluded "<<c.excluded<<" simple "<<c.simple<<" repeats "<<c.duplicates<<'\n';
    if(!cout.flush())throw runtime_error("proposal write");
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
