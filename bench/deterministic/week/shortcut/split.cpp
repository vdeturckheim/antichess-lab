// Extract a search frontier at the selected strategy and keep any
// independently replayable siblings. The frontier never assigns a sign.
#include "profile.inc"
#include "shortcut.hpp"
#define ANTICHESS_CHECK_LIBRARY
#include "bench/deterministic/check.cpp"
#include <cstdint>

namespace {
#ifdef HARD_SEED
// Optional read-only hints for a single side. A board hit never bypasses
// the full prefix, clock and legal-move replay in Split::walk.
void searchWithLibrary(Compact& c, const Board& root, const std::string& key) {
    if (const char *file=std::getenv("WITNESS_POOL"))
        c.pool.open(file,c.target==1);
#ifdef DFPN_WDL
    wdl_filter::probes=wdl_filter::hits=wdl_filter::skipped=wdl_filter::known=0;
#endif
    c.visit(1,root,infinity,infinity,0);
    if (const char *log=std::getenv("WITNESS_LOG")) {
        std::ofstream out(log,std::ios::app);
        out<<key<<'\t'<<c.expanded<<'\t'<<c.hits<<'\t'<<c.pool.hits;
#ifdef DFPN_WDL
        out<<'\t'<<wdl_filter::probes<<'\t'<<wdl_filter::known
           <<'\t'<<wdl_filter::hits<<'\t'<<wdl_filter::skipped;
#endif
        out<<'\n';
        if (!out.flush()) throw std::runtime_error("cannot log witness hits");
    }
}
#endif
struct Split {
    Compact &search;
    std::ostream &missing;
    unsigned limit;
    std::size_t kept = 0, pending = 0;

    // Child numbers are from the opponent's perspective. Prefer a high
    // ratio of the opponent's proof cost to its disproof cost. Use
    // cross multiplication to break ties consistently on different CPUs.
    U select(const Slot &node) const {
#ifdef HARD_SEED
        if (node.pending == graft::marker) return 0;
#endif
        U best = 0;
        for (U i = node.first; i; i = search.tree[i].next) {
            auto &child = search.tree[i];
            if (child.excluded() || child.dn == infinity) continue;
            if (!best ||
                std::uint64_t(child.pn + 1) * (search.tree[best].dn + 1) >
                std::uint64_t(child.dn + 1) * (search.tree[best].pn + 1))
                best = i;
        }
        return best;
    }

    void defer(const std::string &key) {
        missing << key << '\n';
        ++pending;
    }

    void walk(U i, const std::string &key, const Position &board, U depth) {
        const auto &node = search.tree[i];
        if (node.solved() && !node.excluded()) {
            try {
                search.proof.resize(1);
                search.extract(i, 0);
                Shortcut repair{search.proof, {}};
                repair.walk(0, board);
                Verifier verifier{search.proof};
                std::ostringstream out;
                Replay history{{}, {}};
                auto prefix = follow(key, history);
                verifier.path = history.path;
                verifier.check(0, prefix.board, prefix.clock, out);
                Replay replay{out.view(), {}};
                auto root = follow(key, replay);
                auto win = replay.check(root.board, root.clock);
                if (!replay.json.empty() || win != !node.pn)
                    throw std::runtime_error("inconsistent extracted subtree");
                std::cout << key << '\t' << out.view() << '\n';
                ++kept;
            } catch (const DrawRisk &) {
                defer(key);
            } catch (const std::runtime_error &e) {
                // A partial DFPN tree can cross a boundary in the earlier
                // opening prefix. Leave the edge open and retry its parent.
                std::string_view error(e.what());
                if (error != "prefix repetition" && error != "prefix draw risk" &&
                    error != "prefix too deep") throw;
                defer(key);
            }
            return;
        }
        if (depth >= limit || node.excluded() || !node.first)
            return defer(key);
        U best = 0;
        if (board.side == search.target) {
            best = select(node);
            if (!best) return defer(key);
        } else if (node.pending) {
            // Asking for the entire position avoids dropping an implicit
            // opponent reply that hasn't received a search slot.
            return defer(key);
        }
        for (U j = node.first; j; j = search.tree[j].next) {
            if (best && best != j) continue;
            auto move = search.tree[j].get();
            walk(j, key + uci(move), play(board, move), depth + 1);
        }
    }
};
} // namespace

#ifndef SPLIT_LIBRARY
int main(int argc, char **argv) try {
    if (argc != 8)
        throw std::runtime_error("usage: split KEY white|black SLOTS PROFILE SCALE HEIGHT OPEN_FILE");
    const std::string key = argv[1];
    const std::string side = argv[2];
    if (side != "white" && side != "black") throw std::runtime_error("bad side");
    auto slots = std::stoul(argv[3]), scale = std::stoul(argv[5]);
    auto height = std::stoul(argv[6]);
    if (!slots || slots > 250000000 || scale > 32 || !height || height > 90)
        throw std::runtime_error("bad search limit");
    std::ofstream open(argv[7]);
    if (!open) throw std::runtime_error("failed to open output");
    Replay history{{}, {}};
    auto root = follow(key, history);
    using Clock = std::chrono::steady_clock;
    auto started = Clock::now();
    Compact search(slots, 21, scale, 0);
    search.target = side == "black";
    search.cutoff = 90;
    search.profile = std::stoi(argv[4]);
    search.filterBishops = true;
    search.visit(1, Board(root.board), infinity, infinity, 0);
    Split frontier{search, open, U(height)};
    frontier.walk(1, key, root.board, 0);
    open.close();
    if (!open || !std::cout.flush()) throw std::runtime_error("write failed");
    std::cerr << key << ',' << search.expanded << ',' << search.used << ','
              << frontier.kept << ',' << frontier.pending << ','
              << std::chrono::duration<double>(Clock::now() - started).count() << '\n';
} catch (const std::exception &e) {
    std::cerr << e.what() << '\n';
    return 1;
}
#endif
