// Select the actual move from one split, then enumerate every legal
// opponent reply independently of the old search slots and proof tree.
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <fstream>
using namespace std;
int main(int argc, char** argv) try {
    if (argc!=3) throw runtime_error("usage: children ROOT OPEN_FILE");
    const string k=argv[1];
    ifstream missing(argv[2]);
    string first;
    if (!getline(missing,first) || !first.starts_with(k)) throw runtime_error("need an incomplete split");
    if (first==k) return 0;
    Replay h{{},{}};
    const auto at=follow(k,h);
    const auto moves=legal(at.board);
    for (int i=0; i<moves.count; ++i) {
        const auto m=moves.items[i];
        const string child=k+Replay::uci(m);
        if (!first.starts_with(child)) continue;
        cout<<child<<'\n';
        auto board=play(at.board,m);
        const auto replies=legal(board);
        for(int j=0; j<replies.count; ++j) cout<<child+Replay::uci(replies.items[j])<<'\n';
        return 0;
    }
    throw runtime_error("missing legal choice");
} catch (const exception& e) {
    cerr<<e.what()<<'\n';
    return 1;
}
