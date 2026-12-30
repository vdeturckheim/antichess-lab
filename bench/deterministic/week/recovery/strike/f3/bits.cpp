// Independent bitboard check. Construct material indices by set operations
// and regenerate all compulsory captures, quiet moves and promotions.
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#include <bit>
namespace {
constexpr unsigned size=65u*65*65*6;
vector<Bits> cover(size);
bool seen(const Board& b){
    require(!b.turn && popcount(b.side[1])==1 && (b.side[1]&b.pieces[King]));
    auto remaining=b.side[0];
    auto take=[&](Bits pieces){
        if(!(pieces&remaining))return 64;
        auto square=low(pieces&remaining);
        remaining^=bit(square);
        return square;
    };
    int a=take(b.pieces[King]);
    int n=take(b.pieces[Knight]);
    int c=take(~Bits(0));
    require(!remaining);
    int promotion=1;
    if(c!=64){
        while(promotion<7 && !(b.pieces[promotion]&bit(c)))++promotion;
        require(promotion<7);
    }
    return b.side[1]&cover[c+65*n+4225*a+274625*(promotion-1)];
}
bool holds(const Board& b) {
    MoveBuffer<MaxMoves> out;
    expand(b,tables,out);
    require(out.count>=0 && out.count<=MaxMoves);
    for(int i=out.count-1;i>=0;--i)if(seen(b.after(out.moves[i])))return true;
    return !out.count;
}
}
int main(int argc,char** argv)try{
    static_assert(endian::native==endian::little);
    require(argc==2);
    cin.read(reinterpret_cast<char*>(cover.data()),cover.size()*sizeof(Bits));
    require(cin.good()&&cin.peek()==EOF&&!cin.bad());
    Audit a{{},{}};
    auto root=a.start(argv[1]);
    require(seen(root.board));
    uint64_t states=0,edges=0,terminal=0;
    for(size_t index=0;index<cover.size();++index){
        Bits pending=cover[index];
        if(!pending)continue;
        Board b(Position{});
        int code=index;
        auto get=[&](){int value=code%65;code/=65;return value;};
        auto pawn=get(),knight=get(),king=get();
        require(pawn!=64||!code);
        require(pawn==64||code||(pawn>=8&&pawn<56));
        auto put=[&](int square,int type){
            if(square==64)return;
            require(!(b.side[0]&bit(square)));
            b.side[0]|=bit(square);b.pieces[type]|=bit(square);
        };
        put(pawn,code+1);put(knight,Knight);put(king,King);
        require(!(b.side[0]&pending));
        while(pending){
            Bits black=bit(low(pending));pending^=black;
            b.side[1]=black;b.pieces[King]|=black;++states;
            MoveBuffer<MaxMoves> white;
            expand(b,tables,white);
            require(white.count>0&&white.count<=MaxMoves);
            for(int i=0;i<white.count;++i){
                auto child=b.after(white.moves[i]);++edges;
                if(!child.side[1])++terminal;
                else require(holds(child));
            }
            b.pieces[King]^=black;
        }
    }
    cout<<"states "<<states<<" white_moves "<<edges<<" terminal_moves "<<terminal<<'\n';
}catch(const exception&e){cerr<<e.what()<<'\n';return 1;}
