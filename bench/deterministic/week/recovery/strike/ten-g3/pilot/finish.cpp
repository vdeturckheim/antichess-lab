// Build a single proposed winning stream. The replay tools run
// separately and have no tablebase dependency.
#include "guide.inc"
#include "limits.hpp"

namespace {
void prescribe(Search &s, const string &key, State start, const char *file) {
    ifstream input(file);
    if (!input) throw runtime_error("missing candidate histories");
    string line;
    // Independently generated plans can meet on a board and propose
    // different legal moves. First-choice mode builds a candidate only.
    // A bad selection (including a cycle) cannot certify this position.
    const char *policy = getenv("PILOT_MERGE");
    const bool first = policy && string_view(policy) == "first";
    if (policy && !first) throw runtime_error("expected PILOT_MERGE=first");
    size_t lines = 0, conflicts = 0;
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
            if (pos.board.turn == s.side) {
                auto [slot, inserted] = s.prescribed.emplace(identify(pos.board), *found);
                if (!inserted && uci(slot->second) != uci(*found)) {
                    if (!first) throw runtime_error("conflicting candidate choices");
                    ++conflicts;
                }
            }
            suffix.remove_prefix(uci(*found).size());
            pos = pos.after(*found);
        }
    }
    require(input.eof() && !input.bad() && lines > 0);
    if (first) cerr << "conflicting choice occurrences " << conflicts << char(10);
}
}

int main(int argc, char **argv) try {
    if (argc != 5)
        throw runtime_error("usage: WDL=... finish KEY PLAN BUDGET NEW_DIRECTORY");
    const string key(argv[1]);
    Audit a{{}, {}};
    State root = a.start(key);
    Search s;
    s.side = pilotSide();
    require(root.board.turn == pilotTurn(s.side));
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
