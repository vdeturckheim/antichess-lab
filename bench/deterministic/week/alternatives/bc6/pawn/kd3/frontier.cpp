// Split an unfinished pilot without giving WDL guesses a certificate sign.
// Keep every solved sibling as a proposed policy, preserving its full prefix.
#include "extract.inc"

namespace {
struct Frontier : Split {
    void emit(U i, const std::string& key, const Position& b, U depth) {
        if (search.tree[i].pending == Compact::ref)
            i = search.tree[i].first;
        const auto& n = search.tree[i];
        if (n.solved() && !n.excluded() && (!n.pn == (b.side == search.target))) {
            Extract out{search};
            auto root = out.graph(i,b);
            out.reduce();
            if (out.nodes[root].solved) {
                out.write(root,b,key);
                ++kept;
                return;
            }
        }
        if (n.solved() || n.excluded() || depth >= limit || !n.first)
            return defer(key);
        if (b.side == search.target) {
            U j = select(n);
            if (!j) return defer(key);
            auto m = search.tree[j].get();
            return emit(j,key+uci(m),play(b,m),depth+1);
        }
        // The source's pending list may have implicit unexpanded children.
        if (n.pending) return defer(key);
        for (U j = n.first; j; j = search.tree[j].next) {
            auto m = search.tree[j].get();
            emit(j,key+uci(m),play(b,m),depth+1);
        }
    }
};
}

int main(int argc, char** argv) try {
    if (argc != 8)
        throw std::runtime_error("usage: frontier KEY PIECES SLOTS PROFILE SCALE HEIGHT GAPS");
    const std::string key(argv[1]);
    pilot_limit = number(argv[2],3,6);
    unsigned slots = number(argv[3],1,250000000);
    unsigned profile = number(argv[4],0,16);
    unsigned scale = number(argv[5],0,32);
    unsigned height = number(argv[6],1,90);
    const char* limit = std::getenv("PILOT_PRUNE");
    if (limit) number(limit,pilot_limit,6);
    if (!std::getenv("WDL") || setenv("WDL_PIECES",limit ? limit : argv[2],1))
        throw std::runtime_error("WDL setup failed");
    std::ofstream gaps(argv[7]);
    if (!gaps) throw std::runtime_error("cannot write gaps");
    Replay history{{}, {}};
    auto b = follow(key,history);
    Compact search(slots,22,scale,0);
    search.target = pilotSide();
    search.cutoff = 90;
    search.profile = profile;
    search.filterBishops = true;
    search.visit(1,Board(b.board),infinity,infinity,0);
    Frontier splitter{{search,gaps,height}};
    splitter.emit(1,key,b.board,0);
    gaps.close();
    if (!gaps || !std::cout.flush()) throw std::runtime_error("output failed");
    std::cerr << search.tree[1].pn << '\t' << search.tree[1].dn << '\t'
              << search.expanded << '\t' << search.used << '\t' << search.reused << '\t'
              << wdl_filter::probes << '\t' << wdl_filter::known << '\t'
              << splitter.kept << '\t' << splitter.pending << '\n';
    return 0;
} catch (const std::exception& e) {
    std::cerr << e.what() << '\n';
    return 1;
}
