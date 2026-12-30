// Reconstruct the four legal prefixes without using a search database.
#ifdef BITBOARD
#define ANTICHESS_BITS_LIBRARY
#include "bench/deterministic/week/shortcut/bits.cpp"
#else
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#endif
#include <cstring>
using namespace anti;
using namespace std;

static string board_key(const string& line) {
#ifdef BITBOARD
    Audit audit{{},{}};
    const auto p = audit.start(line);
    static_assert(sizeof(p.board) == 9 * sizeof(Bits) + 2 * sizeof(int));
    const auto quiet = p.quiet;
#else
    Replay audit{{},{}};
    const auto p = follow(line, audit);
    static_assert(sizeof(p.board) == 66);
    const auto quiet = p.clock;
#endif
    return string(reinterpret_cast<const char*>(&p.board), sizeof(p.board)) +
           to_string(quiet);
}
int main(int argc, char** argv) try {
    if (argc != 2) throw runtime_error("expected a full history");
    const string root(argv[1]), expected = board_key(root);
    const string prefix = "xc2c4b8c6d1a4d7d5";
    for (string fifth : {"a4c6b7c6c4d5d8d5", "c4d5d8d5a4c6b7c6"})
        for (string eighth : {"d5a2a1a2g4e2e1e2", "g4e2e1e2d5a2a1a2"}) {
            auto path = prefix + fifth + "g2g4c8g4b1c3" + eighth +
                        "a8d8a2a7d8d2a7c7d2b2c1b2g7g5c7e7";
            if (path.size() != root.size() || board_key(path) != expected)
                throw runtime_error("different position");
            cout << path << '\n';
        }
    return 0;
} catch (const exception& e) { cerr << e.what() << '\n'; return 1; }
