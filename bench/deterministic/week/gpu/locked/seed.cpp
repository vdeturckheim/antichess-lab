// Encode each seven-man placement in one bit, with a separate mask for
// quiet play. Captures stop at six-man table hints. These never certify a win.
#include "layout.hpp"
#include <atomic>
#include <memory>
#include <omp.h>
extern "C" size_t load_tables();
extern "C" int probe(const uint8_t*,int,int);

namespace {
using namespace lock7;
using Byte=std::atomic<unsigned char>;
static_assert(Byte::is_always_lock_free);
auto cache=std::make_unique<Byte[]>(1u<<28);
struct Stats {uint64_t boards=0,queries=0,calls=0,miss=0;};

// Six men remain. Exactly four coordinates vary within each class.
// Against a mobile victim both pawn locations follow from turn and
// the file of the capturing side's pawn. Against a pawn the attacker
// is on its original square. Encode the other four men in stable order.
unsigned index6(const Board& b, int victim,int attacker) {
    Bits omit=b.pieces[Pawn];
    unsigned cls=8*b.turn;
    if(victim==Pawn){
        cls+=6+(attacker==King);
        omit|=b.turn?bp:wp;
    }else{
        const auto pawns=b.pieces[Pawn]&b.side[!b.turn];
        check(__builtin_popcountll(pawns)==1,"moving pawn");
        int file=low(pawns)%8;
        check(file>=3 && file<=5,"capture file");
        cls+=3*(victim==King)+file-3;
    }
    unsigned count=0;
    for(int t:{0,1})for(int p:{King,Knight})
        for(Bits a=b.side[t]&b.pieces[p]&~omit;a;a&=a-1){
            cls=(cls<<6)+low(a);
            ++count;
        }
    check(count==4 && cls<(1u<<28),"capture index");
    return cls;
}

bool captured(const Board& b, Stats& stats) {
    MoveBuffer<MaxMoves> moves;
    expand(b,tables,moves);
    check(moves.count>0,"expected forced capture");
    for(int i=0;i<moves.count;i++){
        auto m=moves.moves[i];
        check(bool(b.side[!b.turn]&bit(m.to)),"non-capture in seed");
        auto c=b.after(m);
        auto role=[&](int s){return (b.pieces[Pawn]&bit(s))?Pawn:
                                   ((b.pieces[King]&bit(s))?King:Knight);};
        auto& slot=cache[index6(c,role(m.to),role(m.from))];
        auto v=slot.load(std::memory_order_relaxed);
        ++stats.queries;
        if(!v){
            uint8_t sq[64]{};
            for(int p:{Pawn,Knight,King})for(Bits a=c.pieces[p];a;a&=a-1)
                sq[low(a)]=p+((c.side[1]&bit(low(a)))?8:0);
            auto t=probe(sq,c.turn,-1);
            ++stats.calls;
            v=!t?3:(t==(c.turn?-1:1)?2:1);
            slot.store(v,std::memory_order_relaxed);
        }
        if(v==3)++stats.miss;
        // Missing endpoints cannot support the proposed White win.
        if((v==2)==!b.turn)return v==2;
    }
    return b.turn;
}
}
int main(int argc,char**argv)try{
    check(argc==(layer==35?5:3),"seed KK|KN OUTPUT [E4_E5_RESULT E3_E4_RESULT]");
    double begin=seconds();
    int extra=piece(argv[1]);
    vector<Mask> pushWhite,pushBlack;
    if constexpr(layer==35){
        pushWhite=loadPush(argv[3],extra);
        pushBlack=loadPush(argv[4],extra+16);
    }
    check(getenv("WDL") && load_tables()>0,"WDL is empty");
    Geometry g;
    vector<Mask> roots(Words),quiet(Words);
    vector<Stats> stats(omp_get_max_threads());
    #pragma omp parallel for schedule(dynamic,128)
    for(unsigned row=0;row<Rows;row++){
        auto const& r=g.row[row];
        if(!r.count)continue;
        unsigned k=row/Pairs,n=row%Pairs;
        auto &s=stats[omp_get_thread_num()];
        Bits wa=tables.attacks[King][k]|g.nk[n]|tables.attacks[0][whiteSq];
        for(unsigned h=0;h<64;h++){
            if(bit(h)&(r.white|bp))continue;
            Bits black=bit(h)|bp;
            Bits ba=tables.attacks[King][h]|tables.attacks[1][blackSq];
            unsigned ix=row*64+h;
            for(Bits a=~(black|r.white);a;a&=a-1){
                int j=low(a);
                Bits x=bit(j);
                bool cw=wa&(black|x);
                bool cb=(ba|tables.attacks[extra][j])&r.white;
                ++s.boards;
                if(!cw)quiet[ix].w|=x;
                if(!cb)quiet[ix].b|=x;
                if constexpr(layer==35){
                    // A pawn push resets the clock. For White, one good push
                    // suffices. A bad Black push vetoes the quiet AND rule.
                    if(!((r.white|black|x)&bit(28))){
                        if(!cw && (pushWhite[ix].b&x))roots[ix].w|=x;
                        if(!cb && !(pushBlack[ix].w&x))quiet[ix].b&=~x;
                    }
                }
                if(!cw&&!cb)continue;
                // Both orderings of two Black kings use one set of probes.
                if(extra==King && int(h)>j){
                    auto alt=roots[row*64+j];
                    if(alt.w&bit(h))roots[ix].w|=x;
                    if(alt.b&bit(h))roots[ix].b|=x;
                    continue;
                }
                Board b{};b.ep=-1;
                b.side[0]=r.white;b.side[1]=black|x;
                b.pieces[Pawn]=fixed;b.pieces[Knight]=g.nn[n];
                b.pieces[King]=bit(k)|bit(h);b.pieces[extra]|=x;
                b.turn=0;
                if(cw && captured(b,s))roots[ix].w|=x;
                b.turn=1;
                if(cb && captured(b,s))roots[ix].b|=x;
            }
        }
    }
    Stats all;
    for(auto s:stats){all.boards+=s.boards;all.queries+=s.queries;all.calls+=s.calls;all.miss+=s.miss;}
    check(all.boards==388260120,"wrong placement count");
    std::cout<<"seed\t"<<argv[1]<<'\t'<<omp_get_max_threads()<<'\t'<<all.boards<<'\t'
             <<all.queries<<'\t'<<all.calls<<'\t'<<all.miss<<'\t'<<seconds()-begin<<std::endl;
    std::ofstream out(argv[2],std::ios::binary);
    out.put(char(extra+tag));save(out,roots);save(out,quiet);
    check(bool(out.flush()),"write error");
}catch(const std::exception& e){std::cerr<<e.what()<<'\n';return 1;}
