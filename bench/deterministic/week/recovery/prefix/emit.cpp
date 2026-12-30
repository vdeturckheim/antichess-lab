// Reach a Black solution, then take each position's earliest completed
// occurrence. Two independent full-history checkers must accept the stream.
#include "profile.inc"
#define ANTICHESS_CHECK_LIBRARY
#include "../../../check.cpp"
#include <unordered_map>

using namespace std;
namespace {
string id(const Position &p){
    static_assert(sizeof(Position)==66);
    return {reinterpret_cast<const char*>(&p),sizeof p};
}
// Discard the flag for policy choice only when it adds no capture.
// The stream still needs a separate first visit for each exact verifier key.
string decision(Position p){
    if(p.ep>=0){
        auto moves=legal(p);
        for(int j=0;j<moves.count;++j){
            auto m=moves.items[j];
            if(m.to==p.ep && kind(p.squares[m.from])==Pawn)return id(p);
        }
        p.ep=-1;
    }
    return id(p);
}
struct Emit {
    Compact &s;
    unordered_map<string,Move> policy;
    unordered_set<string> seen;
    size_t visits=0;
    void complete(U i,const Position &p,int depth){
        if(depth>512 || ++visits>20000000)throw runtime_error("traversal bound");
        auto k=decision(p);
        if(policy.contains(k))return;
        const auto &n=s.tree[i];
        if(n.excluded() || (p.side?n.pn:n.dn))throw runtime_error("incomplete plan");
        Move chosen{};
        for(U j=n.first;j;j=s.tree[j].next){
            const auto &e=s.tree[j];
            if(p.side && e.dn)continue;
            chosen=e.get();
            complete(j,play(p,chosen),depth+1);
            if(p.side)break;
        }
        policy.try_emplace(k,chosen);
    }
    void write(const Position &p,int depth=0){
        if(depth>512)throw runtime_error("depth");
        auto k=id(p);
        if(!seen.insert(k).second)return;
        auto moves=legal(p);
        bool enemy=false;
        for(auto pc:p.squares)if(pc && color(pc)!=p.side)enemy=true;
        if(!enemy||!moves.count)return;
        if(p.side){
            auto choice=policy.at(decision(p));
            cout<<Replay::uci(choice)<<'\n';
            write(play(p,choice),depth+1);
        }else{
            sort(moves.items,moves.items+moves.count,[](auto x,auto y){return Replay::uci(x)<Replay::uci(y);});
            for(int j=0;j<moves.count;++j)write(play(p,moves.items[j]),depth+1);
        }
    }
};
}
int main(int argc,char **argv)try{
    if(argc!=5)throw runtime_error("emit KEY CAP PROFILE SCALE");
    auto cap=stoul(argv[2]),scale=stoul(argv[4]);
    if(!cap || cap>250000000 || scale>32)throw runtime_error("budget");
    Replay history{{},{}};
    auto start=follow(argv[1],history);
    Compact s(cap,22,scale,0);
    s.target=1;s.filterBishops=true;s.profile=stoi(argv[3]);s.cutoff=90;
    if(!getenv("PREFIX_ABLATION"))for(const auto &p:history.path){
        Board b(p), root(start.board);
        // A position with different material or pawn squares cannot
        // recur without an irreversible move.
        if(b.pieces[Pawn]==root.pieces[Pawn] &&
           __builtin_popcountll(b.side[0]|b.side[1])==__builtin_popcountll(root.side[0]|root.side[1]))
            s.prefix.push_back(b);
    }
    s.visit(1,Board(start.board),infinity,infinity,0);
    auto &n=s.tree[1];
    cerr<<argv[1]<<'\t'<<s.used<<'\t'<<s.reused<<'\t'<<n.pn<<'\t'<<n.dn<<'\t'<<n.excluded()<<endl;
    if(n.excluded() || (start.board.side?n.pn:n.dn))return 2;
    Emit emit{s};
    emit.complete(1,start.board,0);
    emit.write(start.board);
    if(!cout.flush())throw runtime_error("output");
    cerr<<emit.visits<<'\t'<<emit.policy.size()<<'\t'<<emit.seen.size()<<'\n';
}catch(const exception &e){cerr<<e.what()<<'\n';return 1;}
