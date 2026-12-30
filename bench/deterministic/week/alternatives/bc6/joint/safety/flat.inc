// Exact IDs for at most eight men. An ordinary entry needs the 64 square
// mask and at most 40 bits (side + ep code + eight four-bit piece codes).
// A <=4 piece orbit keeps its existing zero mask and <=42 bit code.
// (0,0) is unused on the reachable graph. Compare both fields on every hit.
#include <bit>
struct Node {
    uint64_t occ=0, men:48=0, status:1=0;
    int64_t prior:15=0;
};
static_assert(sizeof(Node)==16);
struct Flat {
    vector<Node> data;
    size_t mask=0, n=0;
    void reserve(size_t cap) {
        require(cap>=16&&cap<=200000000);auto slots=bit_ceil(cap+cap/4);
        data.resize(slots);mask=slots-1;
    }
    size_t size()const{return n;}
    Node* probe(Id x){
        auto h=(x.occ*0xd6e8feb86659fd93ull)^x.men;
        h^=h>>33;h*=0xff51afd7ed558ccdull;h^=h>>33;
        for(auto j=h&mask;;j=(j+1)&mask){
            auto& v=data[j];
            if((!v.occ&&!v.men)||(v.occ==x.occ&&v.men==x.men))
                return &v;
        }
    }
    bool contains(Id x){auto v=probe(x);return v->occ||v->men;}
    Node& operator[](Id x){
        auto v=probe(x);if(!v->occ&&!v->men){
            require((x.occ||x.men)&&x.men<(1ull<<48)&&n<mask);
            v->occ=x.occ;v->men=x.men;v->prior=-1;++n;
        }return *v;
    }
    Node& at(Id x){auto v=probe(x);require(v->occ||v->men);return *v;}
};
// Keep the literal board in queue order. A canonical orbit here would
// change which legal UCI move a policy byte denotes.
struct Packed {
    uint64_t occ,men;
    Packed(const Board& b):occ(b.side[0]|b.side[1]),men(b.turn+2*(b.ep+1)){
        require(popcount(occ)<=8);
        for(Bits s=occ;s;s&=s-1){
            Bits q=bit(low(s));unsigned t=1;while(!(b.pieces[t]&q))++t;
            men=(men<<4)|(t+(b.side[1]&q?8:0));
        }
    }
    operator Board() const {
        Board b(Position{});
        auto u=men;
        for(Bits s=occ;s;){
            Bits q=bit(63-__builtin_clzll(s));
            b.side[(u>>3)&1]|=q;b.pieces[u&7]|=q;
            s&=~q;u>>=4;
        }
        b.turn=u&1;b.ep=int(u>>1)-1;
        return b;
    }
};
