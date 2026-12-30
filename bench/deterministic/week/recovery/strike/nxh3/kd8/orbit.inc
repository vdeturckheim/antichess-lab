// Transform to an orbit only after reaching at most four pieces. With
// pawns, file reflection preserves captures and promotions. With no pawns,
// every symmetry of the square board preserves all antichess moves.
Id id(const Board& b){
    Id x{b.side[0]|b.side[1],uint64_t(b.turn+2*(b.ep+1))};
    if(popcount(x.occ)>13)return {x.occ,largeBoardId(b)};
    if(popcount(x.occ)<=4&&b.ep<0){
        uint16_t v[4];unsigned size=0;
        for(Bits s=x.occ;s;s&=s-1){
            Bits q=bit(low(s));unsigned t=1;while(!(b.pieces[t]&q))++t;
            v[size++]=low(s)+64*(t+(b.side[1]&q?8:0));
        }
        uint64_t best=~0ull;
        for(int k=0;k<(b.pieces[Pawn]?2:8);++k){
            uint16_t arr[4];
            for(unsigned j=0;j<size;j++){
                int sq=v[j]&63;
                if(k&4)sq=((sq&7)<<3)|(sq>>3);
                if(k&1)sq^=7;
                if(k&2)sq^=56;
                int a=sq+(v[j]&~63);
                unsigned z=j;
                while(z&&arr[z-1]>a){arr[z]=arr[z-1];--z;}
                arr[z]=a;
            }
            uint64_t y=2+b.turn;
            for(unsigned j=0;j<size;j++)y=(y<<10)|arr[j];
            best=min(y,best);
        }
        return {0,best};
    }
    for(Bits s=x.occ;s;s&=s-1){
        Bits q=bit(low(s));unsigned t=1;while(!(b.pieces[t]&q))++t;
        x.men=(x.men<<4)|(t+(b.side[1]&q?8:0));
    }return x;
}
