#pragma once
#include "src/board.hpp"
#include <chrono>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <vector>

namespace lock7 {
using namespace anti;
using std::vector;
constexpr unsigned Pairs=2016, Rows=64*Pairs, Words=Rows*64;
#ifndef LOCK_LAYER
#define LOCK_LAYER 45
#endif
constexpr unsigned layer=LOCK_LAYER;
static_assert(layer==45 || layer==34 || layer==35);
constexpr unsigned whiteSq=(layer/10-1)*8+4, blackSq=(layer%10-1)*8+4;
constexpr unsigned tag=layer==45?0:(layer==34?16:32);
constexpr Bits wp=1ULL<<whiteSq, bp=1ULL<<blackSq, fixed=wp|bp;
struct alignas(16) Mask { Bits w,b; };
static_assert(sizeof(Mask)==16);
struct Row {
    Bits white;
    unsigned count;
    unsigned next[24];
};
inline double seconds() {
    static const auto start=std::chrono::steady_clock::now();
    return std::chrono::duration<double>(std::chrono::steady_clock::now()-start).count();
}
inline void check(bool yes,const char* why) {
    if(!yes)throw std::runtime_error(why);
}
template<class T> void transfer(std::istream& f,vector<T>& a){
    check(bool(f.read((char*)a.data(),a.size()*sizeof(T))),"truncated input");
}
template<class T> void save(std::ostream& f,const vector<T>& a){
    check(bool(f.write((const char*)a.data(),a.size()*sizeof(T))),"write failed");
}
struct Geometry {
    unsigned first[Pairs],last[Pairs],idx[64][64];
    Bits nn[Pairs],nk[Pairs];
    vector<Row> row=vector<Row>(Rows);
    Geometry(){
        unsigned n=0;
        for(unsigned i=0;i<64;i++)for(unsigned j=0;j<i;j++,n++){
            idx[i][j]=idx[j][i]=n;
            first[n]=j;last[n]=i;
            nn[n]=bit(i)|bit(j);
            nk[n]=tables.attacks[Knight][i]|tables.attacks[Knight][j];
        }
        check(n==Pairs,"pair enumeration");
        for(unsigned id=0;id<Rows;id++){
            unsigned k=id/Pairs, p=id%Pairs;
            auto& r=row[id];
            r.white=wp|bit(k)|nn[p];
            if((bit(k)&nn[p])||((bit(k)|nn[p])&fixed))continue;
            for(Bits x=tables.attacks[King][k]&~(r.white|bp);x;x&=x-1)
                r.next[r.count++]=low(x)*Pairs+p;
            for(unsigned a:{first[p],last[p]}){
                unsigned b=first[p]^last[p]^a;
                for(Bits x=tables.attacks[Knight][a]&~(r.white|bp);x;x&=x-1)
                    r.next[r.count++]=k*Pairs+idx[b][low(x)];
            }
            check(r.count>0 && r.count<=24,"missing White quiet move");
        }
    }
};
inline vector<Mask> loadPush(const char* path,int header){
    std::ifstream input(path,std::ios::binary);
    check(input.get()==header,"wrong input layer or promotion");
    vector<Mask> a(Words);
    transfer(input,a);
    check(input.peek()==EOF,"trailing data in push input");
    return a;
}
inline int piece(const std::string& s){
    if(s=="KK")return King;
    if(s=="KN")return Knight;
    throw std::runtime_error("choose KK or KN");
}
}
