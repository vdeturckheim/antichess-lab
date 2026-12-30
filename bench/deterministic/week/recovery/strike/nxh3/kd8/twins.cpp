// Independently validate two equalities between legal full histories.
// Every right-hand side is a direct Black child of the verified root.
#ifdef BITBOARD
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#else
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#endif
using namespace anti;
using namespace std;
namespace {
bool samePosition(const string& first,const string& second){
#ifdef BITBOARD
    Audit a{{},{}},b{{},{}};
    auto x=a.start(first),y=b.start(second);
    if(x.quiet!=y.quiet||x.board.turn!=y.board.turn||x.board.ep!=y.board.ep)return false;
    for(int c=0;c<2;++c)if(x.board.side[c]!=y.board.side[c])return false;
    for(int i=1;i<=6;++i)if(x.board.pieces[i]!=y.board.pieces[i])return false;
    return true;
#else
    Replay a{{},{}},b{{},{}};
    auto x=follow(first,a),y=follow(second,b);
    return x.clock==y.clock&&x.fullmove==y.fullmove&&
           x.board.side==y.board.side&&x.board.ep==y.board.ep&&
           equal(x.board.squares,x.board.squares+64,y.board.squares);
#endif
}
}
int main(int argc,char** argv)try{
    if(argc!=2)throw runtime_error("expected policy root");
    string root=argv[1];
    if(!root.ends_with("e7d8h3f2"))throw runtime_error("unexpected Kd8 history");
    string alt=root.substr(0,root.size()-8)+"c8d7h3f2";
    for(auto [a,b]:{pair{"e7d8","c8d7"},pair{"d7c8","d8e7"}}){
        if(!samePosition(alt+a,root+b))throw runtime_error("distinct positions");
        cout<<alt+a<<'\t'<<root+b<<'\n';
    }
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
