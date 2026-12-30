// Assemble sibling strategy streams with bounded memory. Output is only a
// candidate until independently checked from the complete parent history.
#define CERT_WIDE
#define CERT_LIBRARY
#include "bench/hard-search/check-dag.cpp"
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <bit>
#include <filesystem>

namespace {
using namespace anti;
using cert::check;
using cert::code;
struct Key {
    uint64_t occupied{}, pieces{};
    explicit Key(const Position& board) {
        // Occupancy plus the piece nibbles in square order. The top byte
        // records side and en passant including -1. No fingerprint equality.
        unsigned slot = 0;
        for (unsigned i=0; i<64; ++i) {
            auto pc=board.squares[i];
            if (!pc) continue;
            check(pc<16 && slot<14, "expected at most fourteen pieces");
            occupied |= uint64_t{1}<<i;
            pieces |= uint64_t{pc}<<(4*slot++);
        }
        pieces |= uint64_t(board.ep+1)<<56;
        pieces |= uint64_t(board.side)<<63;
    }
    bool operator==(const Key&) const = default;
};
struct Hash {
    size_t operator()(Key key) const {
        uint64_t x=key.occupied ^ std::rotl(key.pieces,23);
        x=(x^(x>>30))*0xbf58476d1ce4e5b9ULL;
        x=(x^(x>>27))*0x94d049bb133111ebULL;
        return x^(x>>31);
    }
};
void order(Moves& list) {
    std::sort(list.items,list.items+list.count,
              [](Move x,Move y) {return code(x)<code(y);});
}
struct Merge {
    std::unordered_set<Key,Hash> global;
    struct Datum {bool done=false; Move choice{};};
    std::unordered_map<Key,Datum,Hash> local;
    size_t read=0, kept=0;
    void visit(const Position& pos, std::istream& source, unsigned depth, bool emit) {
        check(depth<=512, "input too deep");
        Key key(pos);
        if (emit && !global.insert(key).second) return;
        auto [it,fresh]=local.try_emplace(key);
        if (emit) check(!fresh && it->second.done,"missing source state");
        else if (!fresh) {
            check(it->second.done,"source cycle");
            return;
        }
        auto& state=it->second;
        bool enemy=false;
        for (auto pc:pos.squares) if (pc && color(pc)!=pos.side) enemy=true;
        auto list=legal(pos);
        if (!enemy || !list.count) check(enemy==bool(pos.side),"White terminal");
        else if (pos.side) {
            if (emit) {
                ++kept;
                std::cout<<code(state.choice)<<'\n';
            } else {
                std::string uci;
                check(bool(std::getline(source,uci)), "missing move");
                ++read;
                int i=0;
                while (i<list.count && code(list.items[i])!=uci) ++i;
                check(i<list.count,"bad move");
                state.choice=list.items[i];
            }
            visit(play(pos,state.choice),source,depth+1,emit);
        } else {
            order(list);
            for (int i=0;i<list.count;++i)
                visit(play(pos,list.items[i]),source,depth+1,emit);
        }
        state.done=true;
    }
};
}
int main(int argc,char**argv) try {
    check(argc==3,"usage: union HISTORY DIRECTORY > candidate.dag");
    std::string parent=argv[1];
    Replay history{{},{}};
    auto pos=follow(parent,history);
    check(!pos.board.side,"expected White to move");
    auto moves=legal(pos.board);
    check(moves.count>0,"terminal parent");
    order(moves);
    Merge combine;
    for (int i=0;i<moves.count;++i) {
        auto move=moves.items[i];
        std::ifstream input(std::filesystem::path(argv[2])/(code(move)+".dag"));
        check(bool(input),"missing sibling DAG");
        combine.local.clear();
        combine.visit(play(pos.board,move),input,1,false);
        check(input.peek()==std::char_traits<char>::eof() && !input.bad(),"extra moves");
        combine.visit(play(pos.board,move),input,1,true);
    }
    check(bool(std::cout.flush()),"write failed");
    std::cerr<<"branches "<<moves.count<<" input "<<combine.read<<" kept "<<combine.kept<<'\n';
} catch(const std::exception& error) {
    std::cerr<<error.what()<<'\n';
    return 1;
}
