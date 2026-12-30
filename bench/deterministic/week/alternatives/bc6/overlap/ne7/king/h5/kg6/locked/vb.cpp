// Verify a conditional Black policy using native bitboards.
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#include "bench/deterministic/week/bridge/wdl_filter.hpp"
#include <deque>
#include <unordered_set>
namespace {
uint64_t identify(Board b){
    auto count=popcount(b.side[0]|b.side[1]);
    require(count<=7 && b.ep==-1);
    // With seven men the White pawn on e4 is implicit. The low bit
    // names the turn, the next bit distinguishes six and seven men.
    if(count==7){
        require((b.pieces[Pawn]&b.side[0]&bit(28))!=0);
        b.pieces[Pawn]^=bit(28);
    }
    uint64_t v=1;
    for(int p=1;p<=6;++p)for(auto x=b.pieces[p];x;x&=x-1){
        int i=low(x);
        v=(v<<10)|(p<<7)|((b.side[1]&bit(i))?64:0)|i;
    }
    return (v<<2)|((count==7)?2:0)|b.turn;
}
}
int main(int argc,char** argv)try{
    require(argc==2&&getenv("WDL")&&load_tables());
    Audit a{{},{}};
    auto start=a.start(argv[1]);
    deque<Board> queue;
    unordered_set<uint64_t> seen;
    auto push=[&](const Board& q){
        if(seen.insert(identify(q)).second)queue.push_back(q);
    };
    push(start.board);
    size_t choices=0,terminal=0,edges=0,win=0,other=0;
    while(!queue.empty()){
        Board b=queue.front();queue.pop_front();
        require(b.side[0]);
        int pieces=popcount(b.side[0]|b.side[1]);
        if(pieces==6){
            int val=wdl_filter::query(b);
            if(val==2)++other;
            else{require(val==(b.turn?1:-1));++win;}
            continue;
        }
        require(pieces==7);
        MoveBuffer<MaxMoves> move;
        expand(b,tables,move);
        require(move.count>=0&&move.count<=MaxMoves);
        if(!b.side[1]||!move.count){
            require(b.turn);
            ++terminal;
            continue;
        }
        sort(move.moves,move.moves+move.count,[](Move m,Move n){return uci(m)<uci(n);});
        if(b.turn){
            int n=cin.get();
            require(n>=0&&n<move.count);
            ++choices;
            push(b.after(move.moves[n]));
        }else{
            edges+=move.count;
            for(int j=0;j<move.count;++j)push(b.after(move.moves[j]));
        }
    }
    require(cin.peek()==EOF&&!cin.bad());
    cout<<"states "<<seen.size()<<" choices "<<choices<<" white_moves "<<edges<<" terminals "<<terminal<<" other "<<other<<" black "<<win<<'\n';
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
