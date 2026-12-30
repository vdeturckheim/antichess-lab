// Reconstruct the one specified continuation and enumerate all deviations.
// Leaves are histories, never position hashes. The replay driver checks each
// leaf separately, including the safety certificate at the end of the line.
#ifdef BITBOARD
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#else
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#endif
#include <algorithm>
#include <set>
using namespace std;
using namespace anti;

struct Branch {
    bool black;
    set<string> moves;
};
static Branch legal_at(const string& key) {
#ifdef BITBOARD
    Audit replay{{},{}};
    auto state = replay.start(key);
    replay.push(state);
    Branch branch{bool(state.board.turn), {}};
    for (auto m : state.moves()) branch.moves.insert(uci(m));
#else
    Replay replay{{},{}};
    auto state = follow(key, replay);
    Branch branch{bool(state.board.side), {}};
    auto moves = legal(state.board);
    for (int i=0; i<moves.count; ++i)
        branch.moves.insert(Replay::uci(moves.items[i]));
#endif
    return branch;
}

int main(int argc, char** argv) try {
    if (argc!=4) throw runtime_error("usage: deviations white|black ROOT END");
    const string owner=argv[1], end=argv[3];
    string key=argv[2];
    if ((owner!="black" && owner!="white") || key==end || !end.starts_with(key))
        throw runtime_error("invalid continuation");
    set<string> required;
    while (key!=end) {
        auto branch=legal_at(key);
        string next;
        for (const auto& move : branch.moves) {
            if (end.starts_with(key+move)) {
                if (!next.empty()) throw runtime_error("ambiguous move");
                next=key+move;
            } else if (branch.black!=(owner=="black")) {
                required.insert(key+move);
            }
        }
        if (next.empty()) throw runtime_error("illegal continuation");
        key=next;
    }
    (void)legal_at(key);
    for (auto& k : required) cout<<k<<'\n';
    if (!cout.flush()) throw runtime_error("write failed");
} catch (const exception& e) { cerr<<e.what()<<'\n';return 1; }
