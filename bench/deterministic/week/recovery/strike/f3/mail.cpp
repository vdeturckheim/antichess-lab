// Check an inductive invariant on White-to-move boards. All White moves
// must leave either a terminal Black win or one Black reply inside the set.
// This is a safety test. A cycle is never a proof of a forced win.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <bit>
using namespace std;
using namespace anti;
namespace {
constexpr size_t countAll=6*65*65*65;
vector<uint64_t> safe(countAll);
void need(bool ok){if(!ok)throw runtime_error("unsafe or malformed invariant");}

bool insideCut(const Position& pos){
    int a=64,b=64,c=64,p=Pawn,k=64;
    need(pos.side==0);
    for(int i=0;i<64;++i){
        auto x=pos.squares[i];
        if(!x)continue;
        if(x==(8|King)&&k==64)k=i;
        else if(x==King&&a==64)a=i;
        else if(x==Knight&&b==64)b=i;
        else if(!color(x)&&c==64){c=i;p=kind(x);}
        else throw runtime_error("outside invariant class");
    }
    need(k!=64);
    return safe[(((p-1)*65+a)*65+b)*65+c]&(uint64_t(1)<<k);
}

bool blackCanHold(const Position& pos){
    auto opts=legal(pos);
    if(!opts.count)return true;
    for(int j=0;j<opts.count;++j)if(insideCut(play(pos,opts.items[j])))return true;
    return false;
}
}
int main(int argc,char** argv)try{
    static_assert(endian::native==endian::little);
    need(argc==2);
    cin.read(reinterpret_cast<char*>(safe.data()),sizeof(uint64_t)*countAll);
    need(cin.good()&&cin.peek()==EOF&&!cin.bad());
    Replay replay{{},{}};
    auto root=follow(argv[1],replay);
    need(insideCut(root.board));
    uint64_t states=0,edges=0,terminal=0;
    for(size_t row=0;row<countAll;++row) {
        if(!safe[row])continue;
        int c=row%65,b=(row/65)%65,a=(row/65/65)%65,p=row/65/65/65+1;
        Position pos;
        auto setPiece=[&](int i,int kind){
            if(i!=64){need(!pos.squares[i]);pos.squares[i]=kind;}
        };
        setPiece(a,King);setPiece(b,Knight);setPiece(c,p);
        need(c!=64||p==Pawn);
        need(c==64||p!=Pawn||(c>=8&&c<56));
        for(auto mask=safe[row];mask;mask&=mask-1){
            int k=countr_zero(mask);
            setPiece(k,King|8);
            ++states;
            auto legalMoves=legal(pos);
            need(legalMoves.count>0);
            for(int i=0;i<legalMoves.count;++i){
                auto m=legalMoves.items[i];++edges;
                if(m.to==k)++terminal;
                else need(blackCanHold(play(pos,m)));
            }
            pos.squares[k]=0;
        }
    }
    cout<<"states "<<states<<" white_moves "<<edges<<" terminal_moves "<<terminal<<'\n';
}catch(const exception&e){cerr<<e.what()<<'\n';return 1;}
