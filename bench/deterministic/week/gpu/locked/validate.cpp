// Spot-check the seed and the fixed point by generating legal moves on
// the array board. Deliberately bypass the 28-bit cache and bitboard moves.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include "layout.hpp"
extern "C" size_t load_tables();
extern "C" int probe(const uint8_t*,int,int);

namespace {
using namespace lock7;
struct Address {
    unsigned x;
    Bits y;
    bool get(const vector<Mask>& table,int turn) const {
        auto m=table[x];
        return y & (turn ? m.b : m.w);
    }
};
// Derive a row directly from coordinates, without consulting Geometry.
Address locate(const Position& p,int extra){
    check(p.ep<0 && p.squares[whiteSq]==Pawn && p.squares[blackSq]==Pawn+8,"unlocked pawns");
    int k=-1,n=-1,m=-1,h=-1,j=-1;
    for(int s=0;s<64;++s){
        const int pc=p.squares[s];
        if(!pc || s==int(whiteSq) || s==int(blackSq))continue;
        if(pc==King && k<0)k=s;
        else if(pc==Knight && n<0)n=s;
        else if(pc==Knight && m<0)m=s;
        else if(pc==King+8 && h<0)h=s;
        else if(pc==extra+8 && j<0)j=s;
        else check(false,"unexpected material");
    }
    check(k>=0 && m>=0 && h>=0 && j>=0,"incomplete material");
    return {64*(k*Pairs+(m*(m-1)/2+n))+unsigned(h),bit(j)};
}
Position randomBoard(std::mt19937& rng,int extra){
    Position p;
    p.squares[whiteSq]=Pawn;p.squares[blackSq]=Pawn+8;
    for(int pc:{int(King),int(Knight),int(Knight),King+8,extra+8}){
        unsigned s;
        do s=rng()%64;while(p.squares[s]);
        p.squares[s]=pc;
    }
    return p;
}
struct Stats {
    vector<Mask> pushWhite,pushBlack,prev;
    uint64_t placements=0,quietStates=0,probes=0,edges=0,pushes=0;
    void audit(const Position& board,int extra,const vector<Mask>& roots,
               const vector<Mask>& quiet,const vector<Mask>& reached){
        const Address here=locate(board,extra);
        ++placements;
        for(int t=0;t<2;++t){
            Position p=board;p.side=t;
            const Moves a=legal(p);
            check(a.count>0,"stalemate in locked class");
            bool capture=p.squares[a.items[0].to]!=0;
            bool eligible=!capture,goodPush=false;
            quietStates+=!capture;
            bool val=bool(t);
            for(int i=0;i<a.count;++i){
                auto move=a.items[i];
                check(bool(p.squares[move.to])==capture,"mandatory capture");
                Position q=play(p,move);
                bool child;
                if(capture){
                    check(q.ep<0,"en passant after capture");
                    int wdl=probe(q.squares,q.side,q.ep);
                    check(wdl!=0,"missing table in audit");
                    child=wdl==(q.side?-1:1);
                    ++probes;
                }else if(kind(p.squares[move.from])==Pawn){
                    check(layer==35 && move.to==28,"unexpected push");
                    child=here.get(t?pushBlack:pushWhite,q.side);
                    if(t && !child)eligible=false;
                    if(!t && child)goodPush=true;
                    ++pushes;
                }else{
                    child=locate(q,extra).get(prev.empty()?reached:prev,q.side);
                    ++edges;
                }
                val=t ? (val && child) : (val || child);
            }
            check(here.get(quiet,t)==eligible,"quiet flag");
            check(here.get(roots,t)==((capture && val)||goodPush),"seed mismatch");
            check(here.get(reached,t)==val,"one-step mismatch");
        }
    }
};
}
int main(int argc,char**argv)try{
    using namespace lock7;
    check(argc==(layer==35?5:3),"validate SEED RESULT [E4_E5_RESULT E3_E4_RESULT] < OPENING_KEYS");
    check(getenv("WDL") && load_tables(),"missing WDL");
    std::ifstream seed(argv[1],std::ios::binary),sol(argv[2],std::ios::binary);
    int extra=seed.get()-int(tag);
    check((extra==King||extra==Knight) && sol.get()==extra+int(tag),"material mismatch");
    vector<Mask> roots(Words),quiet(Words),reached(Words);
    transfer(seed,roots);transfer(seed,quiet);transfer(sol,reached);
    check(seed.peek()==EOF && sol.peek()==EOF,"trailing data");
    Stats s;
    if(const char* path=getenv("LOCK_PREV"))s.prev=loadPush(path,extra+tag);
    if constexpr(layer==35){
        s.pushWhite=loadPush(argv[3],extra);
        s.pushBlack=loadPush(argv[4],extra+16);
    }
    std::mt19937 rng(4122026u);
    for(int i=0;i<250000;++i)s.audit(randomBoard(rng,extra),extra,roots,quiet,reached);
    std::string key;
    unsigned index=0,hits=0;
    while(std::getline(std::cin,key)){
        Replay replay{{},{}};
        const auto start=follow(key,replay);
        check(start.clock==0,"expected a clock reset");
        auto p=start.board;
        s.audit(p,extra,roots,quiet,reached);
        const bool hit=locate(p,extra).get(reached,p.side);
        hits+=hit;
        std::cout<<++index<<'\t'<<hit<<'\t'<<key<<'\n';
    }
    check(std::cin.eof() && !std::cin.bad() && (index || layer!=45) && bool(std::cout.flush()),"missing histories");
    std::cerr<<"checked\t"<<s.placements<<"\tquiet_states\t"<<s.quietStates
             <<"\tquiet_edges\t"<<s.edges<<"\tcaptures\t"<<s.probes
             <<"\tpushes\t"<<s.pushes<<"\thistories\t"<<index<<"\tmarked\t"<<hits<<'\n';
}catch(const std::exception& e){std::cerr<<e.what()<<'\n';return 1;}
