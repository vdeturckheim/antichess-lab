// Reversible storage for move-only DAG streams. The archive supplies
// zero outcomes. Always run both verifiers on the decoded stream.
#define ANTICHESS_BITS_LIBRARY
#include "../../../../shortcut/bits.cpp"
#include "stable.hpp"
#include <unordered_map>
using namespace anti;
using namespace std;
namespace {
using Key=__uint128_t;
struct Hash {
    size_t operator()(Key v) const {
        return uint64_t(v) ^ (uint64_t(v>>64)*0x9e3779b97f4a7c15ULL);
    }
};
Key identify(const Board& b){
#include "large.inc"
    Key v=256+((b.ep+1)<<1)+b.turn;
    for(int p=1;p<=6;++p)for(Bits x=b.pieces[p];x;x&=x-1){
        int i=low(x);
        v=(v<<10)|(p<<7)|((b.side[1]&bit(i))?64:0)|i;
    }
    return v;
}
// Lexicographic UCI order, including the king promotion.
unsigned order(Move m) {
    auto square=[](int s){return (s%8)*8+s/8;};
    return (square(m.from)*64+square(m.to))*128+" pnbrqk"[m.promotion];
}
struct Codec {
    bool encode;
    unsigned owner;
    StableTable<Key,bool,Hash> seen;
    size_t choices=0,forced=0;
    void visit(const Board& b,unsigned depth=0) {
        require(depth<=512);
        auto [slot,fresh]=seen.emplace(identify(b),false);
        if(!fresh){require(slot->second);return;}
        MoveBuffer<MaxMoves> a;
        expand(b,tables,a);
        require(a.count<=MaxMoves);
        if(a.count<=0)require((a.count==0)==(b.turn==owner));
        else {
            sort(a.moves,a.moves+a.count,[](Move x,Move y){return order(x)<order(y);});
            if(b.turn==owner){
                ++choices;
                forced+=a.count==1;
                int idx=0;
                if(encode){
                    string line;
                    require(bool(getline(cin,line)) && !cin.eof());
                    while(idx<a.count && uci(a.moves[idx])!=line)++idx;
                    require(idx<a.count && idx<256);
                    if(a.count>1)cout.put(static_cast<char>(idx));
                }else{
                    if(a.count>1)idx=cin.get();
                    require(idx>=0 && idx<a.count);
                    cout<<uci(a.moves[idx])<<'\n';
                }
                visit(b.after(a.moves[idx]),depth+1);
            }else{
                for(int i=0;i<a.count;++i)visit(b.after(a.moves[i]),depth+1);
            }
        }
        slot->second=true;
    }
};
}
int main(int argc,char** argv)try{
    ios::sync_with_stdio(false);
    cin.tie(nullptr);
    if(argc!=4)throw runtime_error("usage: ranks encode|decode white|black KEY");
    string op=argv[1],side=argv[2];
    require((op=="encode"||op=="decode") && (side=="black"||side=="white"));
    Audit audit{{},{}};
    Codec c{op=="encode",unsigned(side=="black")};
    c.visit(audit.start(argv[3]).board);
    require(cin.peek()==EOF && !cin.bad() && bool(cout.flush()));
    cerr<<c.seen.size()<<'\t'<<c.choices<<'\t'<<c.forced<<'\n';
    return 0;
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
