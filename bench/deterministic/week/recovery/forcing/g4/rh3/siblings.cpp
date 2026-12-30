// Emit exactly the off-path moves a defense has to cover. Both rule
// implementations replay the complete history before listing siblings.
#ifdef BITBOARD
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#else
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#endif
#include <iostream>
#include <set>
#include <string>
using namespace std;

int main(int argc, char **argv) try {
    if (argc!=3) throw runtime_error("usage: siblings FIRST LAST");
    string key(argv[1]), goal(argv[2]);
    if (!goal.starts_with(key)) throw runtime_error("wrong prefix");
    while (key!=goal) {
        set<string> moves;
#ifdef BITBOARD
        Audit a{{},{}};
        auto s=a.start(key);
        bool black=s.board.turn;
        if (!s.board.side[0] || !s.board.side[1]) throw runtime_error("terminal");
        for (auto m:s.moves()) moves.insert(uci(m));
#else
        Replay r{{},{}};
        auto s=follow(key,r);
        bool black=s.board.side;
        auto all=legal(s.board);
        for (int i=0;i<all.count;++i) moves.insert(Replay::uci(all.items[i]));
#endif
        string step;
        for (auto m:moves) {
            if (goal.starts_with(key+m)) {
                if (!step.empty()) throw runtime_error("ambiguous move");
                step=m;
            } else {
                // At a Black node White needs protection against every
                // alternative. The child is White to move, and vice versa.
                cout<<(black?"white":"black")<<'\t'<<key+m<<'\n';
            }
        }
        if (step.empty()) throw runtime_error("illegal move");
        key+=step;
    }
    if (!cout.flush()) throw runtime_error("output");
} catch(const exception &e) {
    cerr<<e.what()<<'\n';
    return 1;
}
