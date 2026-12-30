#include "cover.hpp"
#include "bench/deterministic/week/gpu/search-key.hpp"
#include "src/fen.hpp"
#include <iostream>
#include <random>
using namespace cover;

static unsigned brute(const Choices& p,unsigned i=0,unsigned mask=0){
    if(i==p.size())return __builtin_popcount(mask);
    unsigned best=32;
    for(const auto& v:p[i]){
        unsigned next=mask;
        for(auto j:v)next|=1u<<j;
        best=std::min(best,brute(p,i+1,next));
    }
    return best;
}
int main(){
    auto check=[](bool ok){if(!ok)throw std::runtime_error("cover mismatch");};
    auto ep=[&](const char* fen,bool live){
        auto b=anti::parse(fen);
        auto q=b;
        q.ep=-1;
        check((searchKey(q)!=searchKey(b))==live);
        auto copy=b;
        copy.side^=1;
        copy.ep=-1;
        check(searchKey(copy)!=searchKey(q));
    };
    ep("3q1b2/3ppkp1/P7/2p5/8/2N1P3/4N2R/8 w - c6 0 20",false);
    ep("3q1b2/3ppkp1/P7/1Pp5/8/2N1P3/4N2R/8 w - c6 0 20",true);
    ep("8/8/7p/6P1/4P3/8/8/8 b - e3 0 1",false);
    ep("8/8/7p/6P1/3pP3/8/8/8 b - e3 0 1",true);
    // Each individual branch can use two items. Globally, three shared
    // items cost less than two disjoint pairs.
    Choices trap{{{0,1},{4,5,6}},{{2,3},{4,5,6}}};
    Solver solver(trap,7,100);
    auto a=solver.solve();
    check(solver.solve().pick==a.pick);
    check(a.exact && a.joint==3 && a.independent==4);
    auto stop=Solver(trap,7,0).solve();
    check(!stop.exact && stop.joint==4);
    std::mt19937 random(61897);
    for(int t=0;t<5000;++t){
        unsigned boards=1+random()%16;
        Choices p(1+random()%7);
        for(auto& row:p){
            row.resize(1+random()%4);
            for(auto& choice:row)for(unsigned j=0;j<boards;++j)
                if(random()%4==0)choice.push_back(j);
        }
        auto best=brute(p);
        auto out=Solver(p,boards,50000).solve();
        check(out.exact && out.joint==best && out.independent>=best);
        auto partial=Solver(p,boards,random()%7).solve();
        check(partial.joint>=best && partial.joint<=partial.independent);
        if(partial.exact)check(partial.joint==best);
    }
    std::cout<<"5000 exhaustive comparisons passed\n";
}
