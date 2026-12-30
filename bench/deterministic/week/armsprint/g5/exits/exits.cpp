// A fresh, small transposition table per exit. Rust's table readers stay
// live between jobs. Every result is a proposal pending complete replay.
#include <sstream>
#include <fstream>
#include "base.inc"

int main(int argc, char** argv) try {
    if (argc != 6) throw std::runtime_error("usage: exits SLOTS PROFILE SCALE GAPS LOG <keys >paths");
    const unsigned slots = number(argv[1], 1, 250000000);
    const unsigned profile = number(argv[2], 0, 16);
    const unsigned scale = number(argv[3], 0, 32);
    const unsigned owner = pilotSide();
    pilot_limit = 4;
    if (!std::getenv("WDL") || setenv("WDL_PIECES", "6", 1))
        throw std::runtime_error("WDL setup failed");
    std::ofstream gaps(argv[4]), log(argv[5]);
    if (!gaps || !log) throw std::runtime_error("cannot create output");
    std::string key;
    while (std::cin >> key) {
        Replay history{{}, {}};
        auto start = follow(key, history);
        Board root(start.board);
        if (__builtin_popcountll(root.side[0] | root.side[1]) != 5)
            throw std::runtime_error("expected exactly five pieces");
        Compact search(slots, 16, scale, 0);
        search.cutoff = 90;
        search.profile = profile;
        search.target = owner;
        search.filterBishops = true;
        search.visit(1, root, infinity, infinity, 0);
        // Keep all paths private until every reachable vertex has a rank.
        std::ostringstream staging;
        Extract proposal{search, staging};
        bool ok = false;
        try {
            proposal.graph(1, start.board);
            proposal.reduce();
            proposal.write(0, start.board, key);
            ok = true;
        } catch (const std::runtime_error& e) {
            std::cerr << e.what() << '\n';
        }
        if (!staging)
            throw std::runtime_error("draft buffering failed");
        if (ok) std::cout << staging.view();
        else gaps << key << '\n';
        log << ok << '\t' << search.expanded << '\t' << search.used
            << '\t' << search.reused << '\t' << search.tree[1].pn
            << '\t' << search.tree[1].dn << '\t' << key << '\n';
        if (!std::cout || !gaps || !log) throw std::runtime_error("output failure");
    }
    return !std::cin.eof() || !gaps.flush() || !log.flush() || !std::cout.flush();
} catch (const std::exception& e) {
    std::cerr << e.what() << '\n';
    return 1;
}
