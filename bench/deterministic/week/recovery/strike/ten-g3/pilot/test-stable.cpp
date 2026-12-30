// Exercise index collisions, growth with live references and reuse after clear.
#include "stable.hpp"
#include <cassert>
using Key=__uint128_t;
struct Collision { std::size_t operator()(Key)const{return 7;} };
struct Upper { std::size_t operator()(Key key)const{return key>>64;} };
struct Plan {unsigned char good=255,failed=0;int label=0;};
int main(){
    StableTable<Key,bool,Collision> one;
    for(unsigned i=0;i<3000;++i) {
        Key key=Key(i)<<64;
        auto [p,fresh]=one.emplace(key,bool(i&1));
        assert(fresh);
        auto [q,again]=one.emplace(key,!bool(i&1));
        assert(!again && q==p && p->second==bool(i&1));
    }
    assert(one.find(Key(1)<<127)==one.end());
    for(unsigned i=0;i<3000;++i)assert(one.at(Key(i)<<64)==bool(i&1));
    one.clear();
    assert(one.size()==0 && one.find(0)==one.end());
    bool caught=false;
    try{one.at(0);}catch(const std::out_of_range&){caught=true;}
    assert(caught);

    StableTable<Key,Plan,Upper> many;
    Key top=Key(1)<<127;
    auto& saved=many[top];
    saved.good=8;saved.label=-1;
    for(unsigned i=0;i<220000;++i){
        auto& p=many[(Key(i)<<64)|123];
        assert(p.good==255 && !p.label);
        p.label=int(i);
    }
    assert(many.size()==220001 && &many.at(top)==&saved);
    assert(saved.label==-1 && saved.good==8);
    for(unsigned i=0;i<220000;++i)assert(many.at((Key(i)<<64)|123).label==int(i));
    many.clear();
    assert(many[top].good==255 && !many.at(top).label);
}
