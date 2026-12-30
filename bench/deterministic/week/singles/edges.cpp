// Generate one legal two-ply layer at each proposed bottleneck. Retain
// skipped options in the ledger, without offering unsafe histories to CUDA.
#define ANTICHESS_CHECK_LIBRARY
#include "../../check.cpp"
#include <set>
using namespace std;

namespace {
bool valid(const string& k,Start& pos) {
    Replay h{{},{}};
    try {pos=follow(k,h);return true;}
    catch(const runtime_error& e) {
        string msg=e.what();
        if(msg=="prefix repetition"||msg=="prefix draw risk"||msg=="prefix too deep")return false;
        throw;
    }
}
}
int main()try {
    string key;
    set<string> seeds,offered;
    ofstream edges("edges.tsv");
    while(cin>>key){
        if(!seeds.insert(key).second)throw runtime_error("duplicate seed");
        Start s;
        if(!valid(key,s))throw runtime_error("bad path");
        auto options=legal(s.board);
        for(int i=0;i<options.count;++i) {
            auto k=key+Replay::uci(options.items[i]);
            Start child;
            if(!valid(k,child)){
                edges<<key<<'\t'<<k<<"\t-\trisk\n";continue;
            }
            bool opponent=false;
            for(auto pc:child.board.squares)
                if(pc && color(pc)!=child.board.side)opponent=true;
            auto moves=legal(child.board);
            if(!opponent || !moves.count){
                edges<<key<<'\t'<<k<<"\t-\tterminal\n";continue;
            }
            for(int j=0;j<moves.count;++j){
                auto dst=k+Replay::uci(moves.items[j]);
                Start pos;
                bool ok=valid(dst,pos);
                edges<<key<<'\t'<<k<<'\t'<<dst<<'\t'<<(ok?"probe":"risk")<<'\n';
                if(ok && offered.insert(dst).second)
                    cout<<dst<<'\t'<<fen(pos.board,pos.clock,pos.fullmove)<<"\t1\t1\t"<<k<<'\n';
            }
        }
    }
    if(!cin.eof() || seeds.empty() || !cout.flush() || !edges.flush())throw runtime_error("I/O failure");
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
