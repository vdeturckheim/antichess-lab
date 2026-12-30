// Build a single proposed White winning stream. The replay tools run
// separately and have no tablebase dependency.
#include "guide.inc"
#include "limits.hpp"

namespace {
void prescribe(Search &s, const string &key, State start, const char *file) {
    ifstream input(file);
    if (!input) throw runtime_error("missing candidate histories");
    string line;
    size_t lines = 0;
    while (getline(input, line)) {
        require(line.starts_with(key));
        ++lines;
        auto pos = start;
        string_view suffix(line);
        suffix.remove_prefix(key.size());
        unsigned depth = 0;
        while (!suffix.empty()) {
            require(++depth <= 512);
            auto moves = pos.moves();
            auto found = find_if(moves.begin(), moves.end(), [&](Move m) {
                return suffix.starts_with(uci(m));
            });
            require(found != moves.end());
            if (!pos.board.turn) {
                auto [slot, inserted] = s.prescribed.emplace(identify(pos.board), *found);
                if (!inserted && uci(slot->second) != uci(*found))
                    throw runtime_error("conflicting candidate choices");
            }
            suffix.remove_prefix(uci(*found).size());
            pos = pos.after(*found);
        }
    }
    require(input.eof() && !input.bad() && lines > 0);
}
}

int main(int argc, char **argv) try {
    if (argc != 5)
        throw runtime_error("usage: WDL=... finish KEY PLAN BUDGET NEW_DIRECTORY");
    const string key(argv[1]);
    Audit a{{}, {}};
    State root = a.start(key);
    // At most nine header bits plus eleven ten-bit piece records fit
    // in the 128-bit guide identity. Descendants cannot add material.
    require(__builtin_popcountll(root.board.side[0] | root.board.side[1]) <= 11);
    Search s;
    s.side = 0;
    s.budget = number(argv[3], 1, 1000000000);
    require(getenv("WDL") && load_tables() > 0);
    prescribe(s, key, root, argv[2]);
    const filesystem::path dir(argv[4]);
    require(filesystem::create_directory(dir));
    auto then = chrono::steady_clock::now();
    s.out.open(dir / "partial");
    require(bool(s.out));
    try {
        s.write(root.board);
    } catch (const Stop &e) {
        s.out.close();
        filesystem::remove(dir / "partial");
        cerr << "proposal stopped on guide line " << e.line << " after " << s.steps
             << " steps\n";
        return 2;
    }
    s.out.close();
    require(bool(s.out));
    filesystem::rename(dir / "partial", dir / "1.dag");
    auto us = chrono::duration_cast<chrono::microseconds>(chrono::steady_clock::now() - then);
    cout << s.steps << '\t' << s.plans.size() << '\t' << s.marked.size() << '\t'
         << s.choices << '\t' << us.count() << '\n';
    return !cout.flush();
} catch (const exception &e) {
    cerr << e.what() << '\n';
    return 1;
}
