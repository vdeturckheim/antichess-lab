// Read a White move stream, including one stopped at a clean checkpoint.
// Emit candidates only. Two independent replayers must judge every output
// under its own initial history and clock.
#define ANTICHESS_BITS_LIBRARY
#include "shortcut/bits.cpp"
#include <filesystem>
#include <fstream>
#include <unordered_map>

namespace {
using namespace anti;
using namespace std;

// An exact position key for at most eleven pieces, with an interned
// dictionary in a disjoint namespace for larger positions.
using Key = __uint128_t;
struct Hash {
    size_t operator()(Key k) const {
        return uint64_t(k) ^ (uint64_t(k >> 64) * 0x9e3779b97f4a7c15ULL);
    }
};
Key identify(const Board& b) {
#include "large.inc"
    Key v = 256 + ((b.ep + 1) << 1) + b.turn;
    for (int p = 1; p <= 6; ++p) {
        for (Bits x = b.pieces[p]; x; x &= x - 1) {
            int i = low(x);
            v = (v << 10) | (p << 7) | ((b.side[1] & bit(i)) ? 64 : 0) | i;
        }
    }
    return v;
}

struct Record {
    bool complete = false;
    Move move{};
    unsigned run = 0;
};

struct Recovery {
    unordered_map<Key, Record, Hash> states;
    unsigned run = 0;
    ifstream input;
    ofstream output;

    // Run zero reads the original traversal. Later runs re-emit a
    // complete subtree, including transpositions reached outside it.
    bool walk(const State& s, unsigned depth = 0) {
        require(depth <= 512);
        auto [it, fresh] = states.try_emplace(identify(s.board));
        auto& entry = it->second;
        if (run) {
            require(!fresh && entry.complete);
            if (entry.run == run) return true;
            entry.run = run;
        } else if (!fresh) {
            require(entry.complete);
            return true;
        }
        auto legal = s.moves();
        if (legal.empty()) {
            require(!s.board.turn == bool(s.board.side[s.board.turn ^ 1]));
        } else if (!s.board.turn) {
            if (!run) {
                string action;
                if (!getline(input, action)) {
                    require(input.eof() && !input.bad());
                    return false;
                }
                require(!input.eof());
                auto ok = find_if(legal.begin(), legal.end(),
                                  [&](Move m) { return uci(m) == action; });
                require(ok != legal.end());
                entry.move = *ok;
            } else {
                output << uci(entry.move) << '\n';
            }
            if (!walk(s.after(entry.move), depth + 1)) return false;
        } else {
            sort(legal.begin(), legal.end(), [](Move a, Move b) { return uci(a) < uci(b); });
            for (auto m : legal) {
                if (!walk(s.after(m), depth + 1)) return false;
            }
        }
        entry.complete = true;
        return true;
    }
};
}

int main(int argc, char** argv) try {
    if (argc != 4) throw runtime_error("recover ROOT STREAM NEW_DIRECTORY < requested");
    const string root(argv[1]);
    filesystem::path dst(argv[3]);
    Recovery s;
    s.input.open(argv[2]);
    require(bool(s.input));
    s.states.reserve(min<uintmax_t>(20000000, filesystem::file_size(argv[2]) / 3));
    bool complete = s.walk(Audit{{}, {}}.start(root));
    require(s.input.peek() == EOF && !s.input.bad());
    cerr << s.states.size() << " seen, complete=" << complete << '\n';
    require(filesystem::create_directory(dst));
    set<string> requested;
    string key;
    while (getline(cin, key)) {
        require(key.starts_with(root) && requested.insert(key).second);
        auto pos = Audit{{}, {}}.start(key);
        auto it = s.states.find(identify(pos.board));
        if (it == s.states.end() || !it->second.complete) continue;
        require(++s.run != 0);
        s.output.open(dst / (to_string(s.run) + ".dag"));
        require(bool(s.output) && s.walk(pos));
        s.output.close();
        require(bool(s.output));
        cout << key << "\t1\n";
    }
    require(cin.eof() && !cin.bad() && cout.flush());
} catch (const exception& err) {
    cerr << err.what() << '\n';
    return 1;
}
