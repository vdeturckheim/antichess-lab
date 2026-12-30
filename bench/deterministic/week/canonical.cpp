// Scheduling only. Normalize before comparing forced continuations. A
// shared key never substitutes for replay of the original exact history.
#define ANTICHESS_CHECK_LIBRARY
#include "../check.cpp"
int main()try {
    string k;
    while(std::getline(std::cin,k)){
        Replay r{{},{}};
        auto s=follow(k,r);
        auto p=s.board;
        for(unsigned ply=0;ply<16;ply++){
            auto legalMoves=legal(p);
            bool opponent=false;
            for(auto x:p.squares)if(x && color(x)!=p.side)opponent=true;
            if(!opponent || legalMoves.count!=1)break;
            p=play(p,legalMoves.items[0]);
        }
        std::cout<<k<<'\t'<<fen(p,0,1)<<'\n';
    }
    return std::cin.eof() && std::cout.flush()?0:2;
}catch(const std::exception &e){std::cerr<<e.what()<<'\n';return 1;}
