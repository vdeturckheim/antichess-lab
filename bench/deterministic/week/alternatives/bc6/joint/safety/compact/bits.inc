// Use the upstream canonical Key intact. Every reachable, nonempty board
// has at least one occupied square, so a zero locations field is unused.
struct BitSet {
    const size_t cap=replayBudget();
    vector<Key> slots;
    size_t filled=0;
    BitSet():slots(cap+cap/3+16){}
    size_t size()const{return filled;}
    bool add(Key k){
        require(k.locations&&popcount(k.locations)<=8);
        uint64_t h=Hash{}(k);
        h^=h>>33;h*=0xff51afd7ed558ccdULL;h^=h>>33;
        size_t i=(__uint128_t(h)*slots.size())>>64;
        while(slots[i].locations){
            if(slots[i]==k)return false;
            if(++i==slots.size())i=0;
        }
        require(filled<cap);
        slots[i]=k;++filled;
        return true;
    }
};
