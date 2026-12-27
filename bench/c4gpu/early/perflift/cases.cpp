// Reproducible legal-move serialization cases. These synthetic boards
// exercise antichess mechanics and need not arise from an opening.
#define main expand_main
#include "bench/frontier/expand.cpp"
#undef main
#include <array>
#include <algorithm>
#include <numeric>
int main(){
    unsigned id=0;
    auto emit=[&](const std::string& f){
        std::string path="x";
        for(auto n=++id;n;n/=8)path+=char('a'+n%8);
        std::cout<<path<<'\t'<<f<<'\n';
    };
    emit("8/8/8/3Pp3/8/8/8/8 w - e6 0 3");
    emit("8/8/8/8/3pP3/8/8/8 b - e3 0 3");
    emit("8/P7/8/8/8/8/7p/8 w - - 0 1");
    emit("8/P7/8/8/8/8/7p/8 b - - 0 1");
    emit("1k6/P7/8/8/8/8/7p/8 w - - 0 1");
    emit("7k/8/8/8/8/8/8/K7 w - - 98 1");
    emit("7k/8/8/8/8/8/8/K7 w - - 98 1"); // Alias
    emit("7k/8/8/8/8/8/8/K7 w - - 99 1");
    emit("7k/8/8/8/8/8/8/K7 w - - 98 2");
    emit("7k/8/8/8/8/8/8/K7 w - - +4 3");
    emit("7k/8/8/8/8/8/8/K7 w - -  5 4");
    std::mt19937 random(493257);
    std::array<unsigned,64> squares;
    std::iota(squares.begin(),squares.end(),0);
    for(unsigned i=0;i<16000;++i){
        Position p{};
        p.side=random()%2;
        std::shuffle(squares.begin(),squares.end(),random);
        auto n=2+random()%30;
        for(unsigned j=0;j<n;++j)p.squares[squares[j]]=(1+random()%6)|((j%2)<<3);
        emit(fen(p,random()%100,5+i));
    }
}
