// Independent bitboard verification of every move in a safety policy.
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#include <deque>
#include "large.hpp"
#include "order.hpp"
#include <unordered_set>
namespace {
struct Key {
    Bits locations=0,types=0;
    bool operator==(const Key&)const=default;
};
struct Hash {size_t operator()(Key x)const{
    return (x.locations*0x9e3779b97f4a7c15ULL)^(x.types*0x517cc1b727220a95ULL);
}};
// Occupancy and ordered type/color nibbles identify all boards of at most
// 13 men exactly. Larger boards use the exact dictionary.
Key full(const Board& b){
    Key key{b.side[0]|b.side[1],Bits(2*(b.ep+1)+b.turn)};
    if(popcount(key.locations)>13)return {key.locations,largeBoardId(b)};
    for(Bits s=key.locations;s;s&=s-1){
        Bits sq=bit(low(s));int kind=1;
        while(kind<=6&&!(b.pieces[kind]&sq))++kind;
        require(kind<=6);
        key.types=key.types*16+kind+(b.side[1]&sq?8:0);
    }
    return key;
}
// Generate an orbit by optional file reflection and quarter-turns.
// With a pawn present, rotations would change its direction.
Key id(const Board& b){
    Key key=full(b);
    if(popcount(key.locations)>4||b.ep>=0)return key;
    for(int rotate=0;rotate<(b.pieces[Pawn]?1:4);rotate++)
        for(int flip=0;flip<=1;++flip){
            if(!rotate&&!flip)continue;
            Board q(Position{});q.turn=b.turn;
            for(Bits s=b.side[0]|b.side[1];s;s&=s-1){
                // Iterate the original occupancy, as the minimum may change.
                int i=low(s);
                int d=flip?i^7:i;
                for(int k=0;k<rotate;++k)d=8*(d%8)+7-d/8;
                q.side[bool(b.side[1]&bit(i))]|=bit(d);
                for(int t=1;t<=6;++t)if(b.pieces[t]&bit(i))q.pieces[t]|=bit(d);
            }
            auto other=full(q);
            if(other.locations<key.locations||(other.locations==key.locations&&other.types<key.types))
                key=other;
        }
    return key;
}
}
int main(int argc,char** argv)try{
    ios::sync_with_stdio(false);cin.tie(nullptr);
    require(argc==2 || (argc==3 && string_view(argv[2])=="black"));
    const unsigned owner=argc==3;
    Audit a{{},{}};
    auto start=a.start(argv[1]);
    // Audit::start validates the positions before each prefix move. Check
    // its nonterminal endpoint too, as the mailbox follow() does. Keep
    // legal graph cycles inside the safety policy separate from the prefix.
    if(!start.moves().empty()){
        require(start.quiet<99);
        const auto& b=start.board;
        for(const auto& prior:a.path)
            require(prior.turn!=b.turn ||
                    memcmp(prior.side,b.side,sizeof b.side) ||
                    memcmp(prior.pieces,b.pieces,sizeof b.pieces));
    }
    deque<Board> order{start.board};
    unordered_set<Key,Hash> visited{id(start.board)};
    size_t choices=0,terminals=0,edges=0;
    while(!order.empty()){
        Board board=order.front();order.pop_front();
        if(!board.side[owner]){
            require(board.side[owner^1]);
            ++terminals;continue;
        }
        require(board.side[owner^1]);
        MoveBuffer<MaxMoves> out;
        expand(board,tables,out);
        require(out.count>=0&&out.count<=MaxMoves);
        if(!out.count){
            require(board.turn==owner);
            ++terminals;continue;
        }
        sort(out.moves,out.moves+out.count,[](Move x,Move y){
            return uciOrder(x)<uciOrder(y);
        });
        if(board.turn==owner){
            int choice=cin.get();
            require(choice>=0&&choice<out.count);
            out.moves[0]=out.moves[choice];
            out.count=1;
            ++choices;
        }else edges+=out.count;
        for(int i=0;i<out.count;++i){
            Board next=board.after(out.moves[i]);
            if(visited.insert(id(next)).second)order.push_back(next);
        }
    }
    require(cin.peek()==EOF&&!cin.bad());
    cout<<"states "<<visited.size()<<" choices "<<choices<<(owner?" white_moves ":" black_moves ")<<edges<<" terminals "<<terminals<<'\n';
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
