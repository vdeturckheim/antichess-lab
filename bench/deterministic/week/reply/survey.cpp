// Evaluate all candidates under the same DFPN budget. Return a proof
// only when Replay certifies it against the complete move history.
#define HARD_SEED
#define SPLIT_LIBRARY
#include "../shortcut/split.cpp"
#include "../book.hpp"
#include <chrono>
using namespace std;

int main(int argc,char** argv)try {
    if(argc!=6)throw runtime_error("survey DB CAP PROFILE SCALE SIDE");
    unsigned cap=stoul(argv[2]),profile=stoul(argv[3]),scale=stoul(argv[4]),side=stoul(argv[5]);
    if(!cap || cap>110000000 || profile>16 || scale>12 || side>1)throw runtime_error("bad budget");
    ledger::Library lib(argv[1]);
    string k;
    while(cin>>k){
        Replay path{{},{}};
        Start pos;
        try {
            pos=follow(k,path);
        } catch(const runtime_error &e) {
            string msg=e.what();
            if(msg!="prefix repetition" && msg!="prefix draw risk" && msg!="prefix too deep")throw;
            cerr<<k<<"\t0\t1\t1\t0\t0\tunsafe\t-\n";
            continue;
        }
        auto begin=chrono::steady_clock::now();
        auto logResult=[&](int sign,U pn,U dn,size_t nodes,string state,string move) {
            auto t=chrono::duration_cast<chrono::microseconds>(chrono::steady_clock::now()-begin).count();
            cerr<<k<<'\t'<<sign<<'\t'<<pn<<'\t'<<dn<<'\t'<<nodes<<'\t'<<t<<'\t'<<state<<'\t'<<move<<'\n';
        };
        if(auto found=lib.find(k,pos.board)){
            cout<<k<<'\t'<<found->json<<'\n';
            logResult(found->sign,0,0,0,"cache","-");continue;
        }
        Compact c(cap,cap<=2000000?16:20,scale,0);
        c.profile=profile;c.target=side;c.cutoff=90;c.filterBishops=true;
        searchWithLibrary(c,Board(pos.board),k);
        auto &n=c.tree[1];
        if(n.solved() && !n.excluded()){
            ostringstream rejected;
            Split s{c,rejected,8};
            s.walk(1,k,pos.board,0);
            if(s.kept) {
                logResult(n.pn?-1:1,n.pn,n.dn,c.expanded,"replay","-");
                continue;
            }
        }
        ostringstream ignored;
        Split s{c,ignored,8};
        auto pick=s.select(n);
        bool usable=!n.excluded() && n.pn && n.dn && n.pn!=infinity && n.dn!=infinity;
        logResult(0,usable?n.pn:1,usable?n.dn:1,c.expanded,usable?"open":"risk",
                  pick?uci(c.tree[pick].get()):"-");
    }
    if(!cin.eof() || !cout.flush() || !cerr.flush())throw runtime_error("bad stream");
} catch(const exception& e){cerr<<e.what()<<'\n';return 2;}
