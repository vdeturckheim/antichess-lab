#pragma once
// The caller treats an unfavorable hint exactly like a depth cutoff.
// A missing probe permits the search. No table value enters a certificate.
#include <cstdlib>
#include <cstring>
#include <stdexcept>
extern "C" size_t load_tables();
extern "C" int probe(const uint8_t *,int,int);
namespace wdl_filter {
using namespace anti;
struct Entry {
    Board board;
    int value=0;
    bool filled=false;
};
inline size_t probes=0,hits=0,skipped=0,known=0;
inline unsigned limit(){
    auto n=std::getenv("WDL_PIECES");
    unsigned bits=n?std::stoul(n):0;
    if(bits>6)throw std::runtime_error("WDL_PIECES must be at most 6");
    if(bits && (!std::getenv("WDL")||!load_tables()))throw std::runtime_error("missing WDL");
    return bits;
}
inline int query(const Board& b){
    static Entry cache[1u<<17];
    Bits k=b.side[0]^(b.side[1]*0x9e3779b97f4a7c15ULL);
    for(int i=1;i<=6;i++)k=(k^b.pieces[i])*0x517cc1b727220a95ULL;
    auto &e=cache[(k>>47)^unsigned(b.turn)];
    if(e.filled && std::memcmp(&b,&e.board,sizeof b)==0){
        ++hits;
        return e.value;
    }
    uint8_t squares[64]{};
    for(int p=1;p<=6;++p)for(Bits x=b.pieces[p];x;x&=x-1){
        int i=low(x);
        squares[i]=p | ((b.side[1]&bit(i))?8:0);
    }
    ++probes;
    int value=probe(squares,b.turn,b.ep);
    if(value)++known;
    e={b,value,true};
    return value;
}
inline bool skip(const Board& b,unsigned target){
    static const unsigned maxPieces=limit();
    if(!maxPieces || !b.side[0] || !b.side[1] ||
       unsigned(__builtin_popcountll(b.side[0]|b.side[1]))>maxPieces)return false;
    int value=query(b);
    if(!value || value==(unsigned(b.turn)==target?1:-1))return false;
    ++skipped;
    return true;
}
}
