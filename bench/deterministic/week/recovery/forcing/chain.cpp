// Search scheduling only. A partial line is never a certificate.
// Follow moves that leave exactly one opposing reply without a known win.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <algorithm>
#include <charconv>
#include <fstream>
#include <set>
#include <unordered_map>
using namespace std;
using namespace anti;
namespace {
struct Scan {
    unordered_map<string, int> hints;
    set<string> visited;
    size_t left, forced=0, assisted=0, unsafe=0, omitted=0;
    void visit(const string& k, unsigned depth) {
        if(!left) { ++omitted; return; }
        if(!visited.insert(k).second || hints.contains(k)) return;
        Replay prefix{{},{}};
        Start root;
        try { root=follow(k,prefix); }
        catch(const runtime_error& e) {
            string what=e.what();
            if(what=="prefix repetition" || what=="prefix draw risk" || what=="prefix too deep"){
                ++unsafe;return;
            }
            throw;
        }
        --left;
        const auto& b=root.board;
        int total=0,mine=0;
        for(auto pc:b.squares)if(pc){++total;mine+=color(pc)==b.side;}
        cout<<k<<'\t'<<total<<'\t'<<mine<<'\t'<<int(b.side)<<'\n';
        if(!depth || !mine || mine==total)return;
        auto moves=legal(b);
        for(int i=0;i<moves.count;++i) {
            auto m=moves.items[i];
            auto next=play(b,m);
            auto replies=legal(next);
            if(!replies.count)continue;
            string child=k+Replay::uci(m);
            string pending;
            int gaps=0;
            for(int j=0;j<replies.count;++j){
                auto key=child+Replay::uci(replies.items[j]);
                auto it=hints.find(key);
                if(it==hints.end()) {
                    if(++gaps>1)break;
                    pending=std::move(key);
                } else if(it->second<0) {gaps=2;break;}
            }
            if(gaps==1) {
                if(replies.count==1)++forced;else ++assisted;
                visit(pending,depth-1);
            }
        }
    }
};
unsigned limit(string_view s,unsigned cap) {
    unsigned n;
    auto [end,e]=from_chars(s.data(),s.data()+s.size(),n);
    if(e!=errc{}||end!=s.data()+s.size()||!n||n>cap)throw runtime_error("invalid limit");
    return n;
}
}
int main(int argc,char** argv) try {
    if(argc!=4)throw runtime_error("usage: forcing-chain SIGNED_HINTS ROUNDS LIMIT < ROOTS");
    unsigned depth=limit(argv[2],32);
    Scan s{{},{},limit(argv[3],2000000)};
    ifstream f(argv[1]);
    string row;
    while(getline(f,row)){
        istringstream fields(row);
        string key;
        int sign;
        if(!(fields>>key>>sign) || (sign!=1 && sign!=-1) ||
           !s.hints.emplace(key,sign).second)throw runtime_error("bad or duplicate hint");
    }
    if(!f.eof() || f.bad())throw runtime_error("hint read");
    // All hints refer to the player to move. Compare histories only at
    // even ply offsets, never across players or clock histories.
    while(getline(cin,row))s.visit(row,depth);
    if(!cin.eof() || cin.bad() || !cout.flush())throw runtime_error("stream failure");
    cerr<<s.forced<<" forced "<<s.assisted<<" assisted "<<s.unsafe<<" unsafe "
        <<s.omitted<<" omitted\n";
}catch(const exception& e){cerr<<e.what()<<'\n';return 1;}
