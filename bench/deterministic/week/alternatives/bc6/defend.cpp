// Independent bitboard test of the restricted White-win question.
// Black needs one response that wins OR forces the allowance to be
// exceeded. Cache only White-turn positions where Black can do so.
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#include <array>
#include <unordered_set>
namespace {
using Key = array<uint64_t,4>;
struct Hash {
    size_t operator()(const Key& k) const {
        return hash<string_view>{}({reinterpret_cast<const char*>(k.data()),sizeof k});
    }
};
Key label(const Board& b,unsigned q) {
    Key k{b.side[0]|b.side[1],0,0,(q<<8)+unsigned(b.ep+1)};
    unsigned i=0;
    for (auto mask=k[0]; mask; mask&=mask-1) {
        Bits square=mask & -mask;
        unsigned kind=1;
        while (kind<=6 && !(b.pieces[kind]&square)) ++kind;
        require(i<32 && kind<=6);
        uint64_t type=kind+(b.side[1]&square?8:0);
        k[1+i/16]|=type<<(4*(i%16));
        ++i;
    }
    return k;
}
struct Defense {
    unordered_set<Key,Hash> stopped;
    size_t limit;
    bool block(const Board& b,unsigned left) {
        if (!b.side[0]) return false;
        if (!b.side[1]) return true;
        MoveBuffer<MaxMoves> ms;
        if (b.turn) {
            expand(b,tables,ms);
            require(ms.count>=0 && ms.count<=MaxMoves);
            if (!ms.count) return true;
            for (int i=0; i<ms.count; ++i) {
                auto child=b.after(ms.moves[i]);
                unsigned paid=(child.side[0]==b.side[0]);
                if (paid>left || block(child,left-paid)) return true;
            }
            return false;
        }
        auto id=label(b,left);
        if (stopped.contains(id)) return true;
        expand(b,tables,ms);
        require(ms.count>=0 && ms.count<=MaxMoves);
        if (!ms.count) return false;
        for (int i=0;i<ms.count;++i)
            if (!block(b.after(ms.moves[i]),left)) return false;
        if (stopped.size()>=limit) throw length_error("state limit");
        stopped.insert(id);
        return true;
    }
};
}
int main(int argc,char** argv) try {
    require(argc==3);
    auto left=stoull(argv[1]);
    require(left<=32);
    Defense d{{},stoull(argv[2])};
    string key;
    while (cin>>key) {
        Audit a{{},{}};
        auto s=a.start(key);
        auto before=d.stopped.size();
        bool blocked=d.block(s.board,left);
        cout<<key<<'\t'<<left<<'\t'<<d.stopped.size()-before<<'\t'<<int(!blocked)<<'\n';
    }
    require(cin.eof() && cout.flush());
} catch(const exception& e) { cerr<<e.what()<<'\n';return 1; }
