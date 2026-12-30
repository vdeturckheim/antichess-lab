// List the unresolved histories of a Black pilot/finish proposal. This
// diagnostic deliberately assigns no result, even for a complete input.
#define ANTICHESS_BITS_LIBRARY
#include "shortcut/bits.cpp"
#include <unordered_set>
namespace {
using Id = __uint128_t;
struct Hash {
    size_t operator()(Id k) const {
        return uint64_t(k) ^ (uint64_t(k >> 64)*0x9e3779b97f4a7c15ULL);
    }
};
// Use the same ordering and raw en passant field as the candidate writer.
// This diagnostic is only for endings with no more than eleven men.
Id identity(const Board& b) {
    require(__builtin_popcountll(b.side[0]|b.side[1]) <= 11);
    Id id = 256+((b.ep+1)<<1)+b.turn;
    for (int p=1;p<=6;p++) for (Bits x=b.pieces[p];x;x&=x-1) {
        int i = low(x);
        id=(id<<10)|(p<<7)|((b.side[1]&bit(i))?64:0)|i;
    }
    return id;
}
struct List {
    unordered_set<Id,Hash> seen;
    void read(State b, string& path, unsigned d=0) {
        require(d<=512);
        if (!seen.insert(identity(b.board)).second) return;
        auto moves = b.moves();
        if (moves.empty()) return;
        if (b.board.turn) {
            string line;
            require(bool(getline(cin,line)) && !cin.eof());
            if (line=="?") {
                cout << path << '\n';
                return;
            }
            auto j=find_if(moves.begin(),moves.end(),[&](Move m){return uci(m)==line;});
            require(j!=moves.end());
            moves={*j};
        } else {
            sort(moves.begin(),moves.end(),[](Move a,Move b){return uci(a)<uci(b);});
        }
        for (Move m:moves) {
            auto n=path.size();
            path+=uci(m);
            read(b.after(m),path,d+1);
            path.resize(n);
        }
    }
};
}
int main(int argc,char** argv) try {
    require(argc==2);
    string key=argv[1];
    List list;
    Audit audit{{},{}};
    list.read(audit.start(key),key);
    require(cin.peek()==EOF && !cin.bad() && cout.flush());
} catch (const exception& e) {
    cerr << e.what() << '\n';
    return 1;
}
