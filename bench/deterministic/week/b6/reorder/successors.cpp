// Generate an exact legal edge list and a separate scout queue. A move
// back into the history remains an obligation and gets no outcome.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <set>
int main(int argc,char** argv)try{
    if(argc!=2)throw runtime_error("usage: successors 1|-1 < parents");
    string sign(argv[1]);
    if(sign!="1"&&sign!="-1")throw runtime_error("sign");
    std::set<string> seen;
    string parent;
    while(getline(std::cin,parent)){
        if(!seen.insert(parent).second)throw runtime_error("duplicate parent");
        Replay before{{},{}};
        const Start s=follow(parent,before);
        auto moves=legal(s.board);
        bool opponent=false;
        for(auto x:s.board.squares)if(x && color(x)!=s.board.side)opponent=true;
        if(!opponent || !moves.count)continue;
        for(int j=0;j<moves.count;++j){
            auto key=parent+Replay::uci(moves.items[j]);
            try{
                Replay after{{},{}};
                const Start t=follow(key,after);
                std::cout<<key<<'\t'<<fen(t.board,t.clock,t.fullmove)<<'\t'<<sign<<"\t1\t"<<parent<<'\n';
            }catch(const runtime_error& e){
                string_view msg(e.what());
                if(msg!="prefix repetition" && msg!="prefix draw risk")throw;
                std::cout<<key<<"\t-\t0\t0\t"<<parent<<'\n';
            }
        }
    }
    if(!std::cin.eof() || std::cin.bad() || !std::cout.flush())throw runtime_error("I/O");
}catch(const std::exception& e){std::cerr<<e.what()<<'\n';return 1;}
