// Compute maximal black occupancy avoiding an immediate last-piece offer.
#include <bit>
#include <cstdint>
#include <iostream>
#include <string>
#include <cstdlib>
using Set = uint64_t;
Set bit(int i) { return Set(1) << i; }
Set reach(int s, int type, Set blockers) {
    Set hit = 0;
    int x = s % 8, y = s / 8;
    for (int dx = -2; dx <= 2; ++dx) for (int dy = -2; dy <= 2; ++dy) {
        int r = dx*dx + dy*dy;
        if (r == 0) continue;
        bool ok[] = {dy == -1 && std::abs(dx) == 1, r == 5, r == 2,
                     r == 1, r <= 2, r <= 2};
        if (!ok[type]) continue;
        for (int a=x+dx,b=y+dy; a>=0 && a<8 && b>=0 && b<8; a+=dx,b+=dy) {
            Set t=bit(a+8*b);
            hit |= t;
            if (type<2 || type==5 || (blockers&t)) break;
        }
    }
    return hit;
}
#ifndef REACH_ONLY
int main() {
    std::string roles="PNBRQK";
    std::cout<<"white,square,allowed,maximum,rounds,witness\n";
    for (int w=1;w<6;w++) for(int i=0;i<64;i++) for(int mask=1;mask<64;mask++){
        std::string names;
        for(int k=0;k<6;k++) if(mask>>k&1) names+=roles[k];
        Set targets=reach(i,w,0);
        Set old=~(targets|bit(i));
        int rounds=0;
        for (;;) {
            Set next=0;
            std::string witness(64,'.');
            for (Set u=old;u;u&=u-1) {
                int s=std::countr_zero(u);
                for(int k=0;k<6;k++) {
                    if (!(mask>>k&1) || (!k && (s<8 || s>=56))) continue;
                    if (reach(s,k,old)&targets) continue;
                    next|=bit(s);
                    witness[s]=roles[k];
                    break;
                }
            }
            if(next==old){
                std::cout<<roles[w]<<','<<i<<','<<names<<','<<std::popcount(old)
                         <<','<<rounds<<','<<witness<<'\n';
                break;
            }
            rounds++;
            old=next;
        }
    }
    return 0;
}
#endif
