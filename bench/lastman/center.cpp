#define REACH_ONLY
#include "envelope.cpp"
#include <array>
#include <vector>
#include <utility>
#include <algorithm>

using Sites = std::vector<std::pair<int,std::string>>;
void enumerate(const Sites &sites, unsigned j, std::string &board, Set occ, Set targets,
               std::vector<std::string> &misses) {
    if (j==sites.size()) {
        if (!occ) return;
        for(Set u=occ;u;u&=u-1){
            int s=std::countr_zero(u);
            if (reach(s,std::string("PNBRQK").find(board[s]),occ)&targets) return;
        }
        misses.push_back(board);
        return;
    }
    auto [sq,roles]=sites[j];
    enumerate(sites,j+1,board,occ,targets,misses);
    for(char c:roles) {
        board[sq]=c;
        enumerate(sites,j+1,board,occ|bit(sq),targets,misses);
    }
    board[sq]='.';
}
int main(){
    for (int i : {27,28,35,36}) {
        std::string roles="PNBRQK",board(64,'.');
        Set targets=reach(i,4,0), occ=~(targets|bit(i));
        Sites sites;
        for (;;) {
            Set next=0;
            sites.clear();
            for(Set u=occ;u;u&=u-1){
                int s=std::countr_zero(u);
                std::string safe;
                for(int k=0;k<6;k++)
                    if ((k || (s>=8 && s<56)) && !(reach(s,k,occ)&targets))
                        safe+=roles[k];
                if(!safe.empty()){sites.emplace_back(s,safe);next|=bit(s);}
            }
            if(next==occ) break;
            occ=next;
        }
        for(auto [s,r]:sites)std::cerr<<i<<','<<s<<','<<r<<'\n';
        std::vector<std::string> misses;
        enumerate(sites,0,board,0,targets,misses);
        std::sort(misses.begin(),misses.end());
        for(auto &s:misses)std::cout<<i<<','<<s<<'\n';
    }
}
