// Reconstruct the entire partial Black strategy from its live obligations.
// At a White turn, all children absent from the path union need proofs.
// At a Black turn there must be one consistent move, even across live paths.
#define ANTICHESS_CHECK_LIBRARY
#include "../../check.cpp"
#include <map>
#include <set>
using namespace std;

int main(int argc, char** argv) try {
    if (argc != 3) throw runtime_error("usage: siblings ROOT parents.txt < open.txt");
    const string root = argv[1];
    ofstream parents(argv[2]);
    if (!parents) throw runtime_error("cannot write parents");
    map<string, set<string>> edges;
    set<string> open;
    string key;
    while (getline(cin, key)) {
        if (!key.starts_with(root) || key == root || !open.insert(key).second)
            throw runtime_error("invalid or duplicate obligation");
        Replay history{{}, {}};
        if (!follow(key, history).board.side)
            throw runtime_error("expected Black to play at each gap");
        while (key != root) {
            auto size = key.size() - (key.back() >= '1' && key.back() <= '8' ? 4 : 5);
            if (size < root.size()) throw runtime_error("misaligned key");
            auto parent = key.substr(0, size);
            edges[parent].insert(key.substr(size));
            key = parent;
        }
    }
    if (open.empty()) throw runtime_error("missing obligations");
    for (auto& [p, moves] : edges) {
        if (open.contains(p)) throw runtime_error("nested obligations");
        parents << p << '\n';
        Replay history{{}, {}};
        auto b = follow(p, history).board;
        if (b.side && moves.size() != 1) throw runtime_error("conflicting Black choices");
        auto legal = anti::legal(b);
        for (int i = 0; i < legal.count; ++i) {
            auto move = Replay::uci(legal.items[i]);
            if (!moves.erase(move) && !b.side) cout << p + move << '\n';
        }
        if (!moves.empty()) throw runtime_error("illegal edge");
    }
    return cout.flush() && parents.flush() ? 0 : 1;
} catch (const exception& e) {
    cerr << e.what() << '\n';
    return 1;
}
