// Join already checked White wins and safety policies by full history.
// This is a structural check. Its input leaves must themselves have passed
// the two outcome verifiers before calling this routine.
#include <set>
#include <string>
#include <iostream>
#include <vector>
#ifdef USE_BITS
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#else
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#endif

namespace {
using namespace std;
struct Join {
    set<string> leaves;
    size_t matched=0,white=0,black=0;
    void inspect(const string& key){
        if(leaves.contains(key)){++matched;return;}
        vector<string> moves;
#ifdef USE_BITS
        Audit r{{},{}};
        auto pos=r.start(key);
        bool all=pos.board.turn;
        for(auto m:pos.moves())moves.push_back(uci(m));
#else
        Replay r{{},{}};
        auto pos=follow(key,r);
        bool all=pos.board.side;
        auto list=legal(pos.board);
        for(int i=0;i<list.count;++i)moves.push_back(Replay::uci(list.items[i]));
#endif
        if(moves.empty())throw runtime_error("unexpected terminal");
        size_t used=0;
        for(auto& m:moves){
            string child=key+m;
            auto it=leaves.lower_bound(child);
            if(it!=leaves.end()&&it->starts_with(child)){
                ++used;
                inspect(child);
            }else if(all)throw runtime_error("uncovered Black move "+child);
        }
        if(!all&&used!=1)throw runtime_error("need one White strategy");
        if(all)black+=used;
        else ++white;
    }
};
}
int main(int argc,char**argv)try{
    if(argc!=2)throw runtime_error("usage: connect ROOT <verified-keys");
    Join j;
    for(string key;getline(cin,key);){
        if(!j.leaves.insert(key).second)throw runtime_error("duplicate leaf");
    }
    if(!cin.eof()||j.leaves.contains(argv[1]))throw runtime_error("invalid input");
    j.inspect(argv[1]);
    if(j.matched!=j.leaves.size())throw runtime_error("unused leaf");
    cout<<"white_choices "<<j.white<<" black_moves "<<j.black<<" boundaries "<<j.matched<<'\n';
}catch(const std::exception& e){std::cerr<<e.what()<<'\n';return 1;}
