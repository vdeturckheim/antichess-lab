#pragma once
#include <algorithm>
#include <cstdint>
#include <limits>
#include <memory>
#include <stdexcept>
#include <utility>
#include <vector>

// Only the operations needed by the completion traversal. Plans can be
// held by reference across recursive insertions. Indices are one-based,
// zero is the end of a chain. Never accept a hash as a board identity.
template<class K,class V,class Hash>
class StableTable {
    static_assert(sizeof(K)==16);
    using Index=std::uint32_t;
    static constexpr unsigned shift=15;
    static constexpr Index count=Index(1)<<shift;
    struct Cell {
        std::uint64_t low,high;
        Index next;
        V second;
        bool matches(K k)const{
            return low==std::uint64_t(k)&&high==std::uint64_t(k>>64);
        }
    };
    std::vector<std::unique_ptr<Cell[]>> pages;
    std::vector<Index> heads=std::vector<Index>(1024);
    Index used=0;
    Cell& get(Index i){
        --i;
        return pages[i>>shift][i&(count-1)];
    }
    static std::size_t index(K k,std::size_t n) {
        // Board encodings end with a square number. Spread the high bits
        // over the low ones before indexing a power-of-two bucket array.
        std::uint64_t x=Hash{}(k);
        x=(x^(x>>30))*0xbf58476d1ce4e5b9ULL;
        x=(x^(x>>27))*0x94d049bb133111ebULL;
        return (x^(x>>31))&(n-1);
    }
    void grow(){
        std::vector<Index> more(heads.size()*2);
        for(Index i=1;i<=used;++i){
            Cell& c=get(i);
            auto& head=more[index(K(c.low)|(K(c.high)<<64),more.size())];
            c.next=head;
            head=i;
        }
        heads.swap(more);
    }
public:
    std::size_t size()const{return used;}
    void clear(){
        std::fill(heads.begin(),heads.end(),Index(0));
        used=0;
    }
    Cell* end(){return nullptr;}
    Cell* find(K k){
        for(auto i=heads[index(k,heads.size())];i;i=get(i).next){
            auto& c=get(i);
            if(c.matches(k))return &c;
        }
        return end();
    }
    std::pair<Cell*,bool> emplace(K k,V value){
        if(auto* c=find(k))return {c,false};
        if(used==std::numeric_limits<Index>::max())throw std::length_error("position index exhausted");
        if(used==heads.size())grow();
        if((used>>shift)==pages.size())pages.emplace_back(std::make_unique<Cell[]>(count));
        Index& head=heads[index(k,heads.size())];
        Cell& c=get(++used);
        c={std::uint64_t(k),std::uint64_t(k>>64),head,value};
        head=used;
        return {&c,true};
    }
    V& operator[](K k){return emplace(k,V{}).first->second;}
    V& at(K k){
        if(auto* p=find(k))return p->second;
        throw std::out_of_range("state not in traversal");
    }
};
