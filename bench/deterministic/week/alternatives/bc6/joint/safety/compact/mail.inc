// Keep literal queue entries distinct from the orbit used in the visited set.
// Ten bits encode a square and a nonzero piece code. With at most eight men,
// the complete literal key including turn and en passant fits in 88 bits.
using Wide=__uint128_t;
struct MailPacked {
    Wide value;
    explicit MailPacked(const Position& p):value(0){
        unsigned count=0;
        for(unsigned i=0;i<64;i++){
            unsigned v=p.squares[i];
            if(!v)continue;
            expect(v<16&&++count<=8);
            value=(value<<10)+(i<<4)+v;
        }
        expect(count&&p.ep>=-1&&p.ep<64&&p.side<=1);
        value=(value<<8)+2*(p.ep+1)+p.side;
    }
    operator Position()const{
        auto x=value;
        Position p{};
        p.side=x&1;
        p.ep=int((x&255)>>1)-1;
        for(x>>=8;x;x>>=10)p.squares[(x>>4)&63]=x&15;
        return p;
    }
};
struct MailSet {
    const size_t cap=replayBudget();
    vector<Wide> slots;
    size_t filled=0;
    MailSet():slots(cap+cap/3+16){}
    size_t size()const{return filled;}
    bool add(const Position& p){
        const auto literal=MailPacked(p).value;
        const auto s=orbit(p);
        Wide x=literal;
        if(s.size()!=sizeof(Position)){
            // 255 cannot be the turn / en passant byte of a legal board.
            expect(s.size()==8);
            uint64_t v;
            memcpy(&v,s.data(),8);
            x=(Wide(v)<<8)|255;
        }
        // Hashes choose probe positions. Identity always uses the full key.
        uint64_t h=uint64_t(x)^(uint64_t(x>>64)*0xe7037ed1a0b428dbULL);
        h=(h^(h>>30))*0xbf58476d1ce4e5b9ULL;
        h=(h^(h>>27))*0x94d049bb133111ebULL;
        size_t i=(Wide(h^(h>>31))*slots.size())>>64;
        while(slots[i]){
            if(slots[i]==x)return false;
            if(++i==slots.size())i=0;
        }
        expect(filled<cap);
        slots[i]=x;++filled;
        return true;
    }
};
