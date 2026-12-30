#ifdef BIT_CHECK
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#else
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#endif
#include "material.hpp"
#include <set>
#include <vector>
using namespace std;
namespace {
void ensure(bool good){if(!good)throw runtime_error("invalid certificate");}
#ifdef BIT_CHECK
using Pos=Board;
using Id=array<Bits,10>;
Id guardId(const Pos& b){
    return {b.side[0],b.side[1],b.pieces[1],b.pieces[2],b.pieces[3],
            b.pieces[4],b.pieces[5],b.pieces[6],Bits(b.turn),Bits(b.ep+1)};
}
#else
using namespace anti;
using Pos=Position;
using Id=string;
Id guardId(const Pos& p){
    static_assert(sizeof p==66);
    return Id(reinterpret_cast<const char*>(&p),sizeof p);
}
#endif
}
int main(int argc,char **argv) try {
    ensure(argc==2);
#ifdef BIT_CHECK
    Audit a{{},{}};
    Pos root=a.start(argv[1]).board;
#else
    Replay r{{},{}};
    Pos root=follow(argv[1],r).board;
#endif
    vector<Pos> order{root};
    set<Id> seen{guardId(root)};
    size_t choices=0,targets=0,edges=0,ends=0;
    guard::Test test;
    for(size_t i=0;i<order.size();++i){
        Pos state=order[i];
        array<char,64> board{};
        vector<pair<string,Pos>> children;
        bool black=false,white=false,turn=false;
#ifdef BIT_CHECK
        turn=state.turn;
        black=state.side[1]!=0;
        white=state.side[0]!=0;
        for(int j=0;j<64;++j)for(int k=1;k<=6;++k)if(state.pieces[k]&anti::bit(j))
            board[j]=(state.side[1]&anti::bit(j)?" pnbrqk":" PNBRQK")[k];
        MoveBuffer<MaxMoves> moves;
        expand(state,tables,moves);
        ensure(moves.count<=MaxMoves && (!white || moves.count>=0));
        for(int j=0;j<moves.count;++j){
            auto m=moves.moves[j];
            children.emplace_back(uci(m),state.after(m));
        }
#else
        turn=state.side;
        for(int j=0;j<64;++j)if(auto pc=state.squares[j]){
            (color(pc)?black:white)=true;
            board[j]=(color(pc)?" pnbrqk":" PNBRQK")[kind(pc)];
        }
        auto moves=legal(state);
        for(int j=0;j<moves.count;++j){
            auto m=moves.items[j];
            children.emplace_back(Replay::uci(m),play(state,m));
        }
#endif
        int code=cin.get();ensure(code>=0 && black);
        if(!white||children.empty()){
            ensure(code==253 && (!white||!turn));++ends;continue;
        }
        if(code==255){ensure(test.safe(board));++targets;continue;}
        sort(children.begin(),children.end(),[](auto& a,auto& b){return a.first<b.first;});
        auto enqueue=[&](const Pos& p){
            if(seen.insert(guardId(p)).second)order.push_back(p);
        };
        if(turn){
            ensure(code==254);
            edges+=children.size();
            for(const auto& c:children)enqueue(c.second);
        }else{
            ensure(code<253 && size_t(code)<children.size());
            enqueue(children[code].second);
            ++choices;
        }
    }
    ensure(cin.peek()==EOF && !cin.bad());
    cout<<argv[1]<<'\t'<<seen.size()<<'\t'<<choices<<'\t'<<edges<<'\t'<<ends<<'\t'<<targets<<'\n';
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
