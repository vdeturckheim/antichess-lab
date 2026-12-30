// Solve only the last missing child of a candidate losing parent.
// Unknowns, path exclusions and unsafe proofs remain open.
#define SPLIT_LIBRARY
#include "bench/deterministic/week/shortcut/split.cpp"
#include <set>
int main(int argc,char** argv)try{
    if(argc!=2)throw std::runtime_error("usage: finish SLOTS < keys");
    unsigned slots=std::stoul(argv[1]);
    if(slots<512||slots>10000000)throw std::runtime_error("slots");
    std::set<std::string> done;
    std::string k;
    while(std::cin>>k){
        if(!done.insert(k).second)continue;
        Replay history{{},{}};
        Start state;
        try{state=follow(k,history);}
        catch(const std::runtime_error& e){
            std::string_view why=e.what();
            if(why!="prefix repetition"&&why!="prefix draw risk"&&why!="prefix too deep")throw;
            std::cerr<<k<<"\t0\t0\t0\t1\n";continue;
        }
        Compact c(slots,16,4,0);
        c.target=state.board.side;
        c.profile=14;
        c.cutoff=90;
        c.filterBishops=true;
        c.visit(1,Board(state.board),infinity,infinity,0);
        std::ostringstream ignore;
        Split frontier{c,ignore,0};
        frontier.walk(1,k,state.board,0);
        std::cerr<<k<<'\t'<<c.expanded<<'\t'<<c.used<<'\t'<<frontier.kept<<'\t'<<frontier.pending<<'\n';
    }
    if(!std::cin.eof()||done.empty()||!std::cout.flush()||!std::cerr.flush())
        throw std::runtime_error("I/O");
}catch(const std::exception& e){std::cerr<<e.what()<<'\n';return 1;}
