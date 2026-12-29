#include "k3.hpp"
#include "compact.inc"
#include <unordered_map>
#include <unordered_set>

namespace {
using Key = std::string;
Key key(const Position &p) {
    static_assert(sizeof(Position) == 66);
    return {reinterpret_cast<const char *>(&p), sizeof p};
}

// Never expand all paths through a shared subtree. Record the smallest
// height among the witnesses actually seen for each exact position.
// A child selected in the second pass must have strictly lower height.
struct Strategy {
    const Compact &search;
    std::unordered_map<U, U> memo;
    std::unordered_map<Key, std::pair<U, U>> best;
    std::unordered_set<Key> emitted;

    U measure(U id, const Position &p) {
        auto &v = search.tree[id];
        if (!v.solved() || v.excluded() || (!v.pn) != bool(p.side))
            throw std::runtime_error("invalid strategy edge");
        if (auto it = memo.find(id); it != memo.end()) {
            if (!it->second) throw std::runtime_error("cyclic witness");
            return it->second;
        }
        memo[id] = 0;
        U height = 1;
        for (U j = v.first; j; j = search.tree[j].next) {
            const auto &child = search.tree[j];
            if (p.side && child.dn) continue;
            height = std::max(height, 1 + measure(j, play(p, child.get())));
            if (p.side) break;
        }
        auto &choice = best[key(p)];
        if (!choice.first || choice.first > height) choice = {height, id};
        return memo[id] = height;
    }

    void emit(const Position &p, U limit, std::ostream &out) {
        auto state = key(p);
        auto [height, id] = best.at(state);
        if (height >= limit) throw std::runtime_error("nondecreasing rank");
        if (!emitted.insert(state).second) return;
        std::vector<Move> moves;
        for (U j = search.tree[id].first; j; j = search.tree[j].next) {
            const auto &child = search.tree[j];
            if (p.side && child.dn) continue;
            moves.push_back(child.get());
            if (p.side) {
                out << uci(child.get()) << '\n';
                break;
            }
        }
        std::sort(moves.begin(), moves.end(),
                  [](Move a, Move b) { return uci(a) < uci(b); });
        for (auto move : moves) emit(play(p, move), height, out);
    }
};
} // namespace

int main(int argc, char **argv) try {
    if (argc != 4) throw std::runtime_error("usage: solve TABLE|- OUTPUT PROFILE <FEN");
    const auto profile = std::string_view(argv[3]);
    if (profile != "14" && profile != "16") throw std::runtime_error("expected 14 or 16");
    using Clock = std::chrono::steady_clock;
    auto start = Clock::now();
    bool useTable = std::string_view(argv[1]) != "-";
    if (useTable) {
        std::ifstream input(argv[1], std::ios::binary);
        k3::reachable.resize(k3::capacity);
        if (!input.read(reinterpret_cast<char *>(k3::reachable.data()), k3::capacity)
            || input.peek() != EOF)
            throw std::runtime_error("wrong table length");
    }
    std::string fen;
    std::getline(std::cin, fen);
    Position p = parse(fen);
    Compact search(profile == "14" ? 35000000 : 95000000, 21, 0, 0);
    search.profile = std::stoi(argv[3]);
    search.cutoff = 90;
    search.target = 1;
    search.filterBishops = true;
    search.visit(1, Board(p), infinity, infinity, 0);
    auto searched = Clock::now();
    const auto &root = search.tree[1];
    bool candidate = root.solved() && !root.excluded() && (!root.pn) == bool(p.side);
    std::size_t states = 0;
    if (candidate) {
        Strategy strategy{search, {}, {}, {}};
        strategy.measure(1, p);
        std::ofstream out(argv[2]);
        strategy.emit(p, infinity, out);
        out.close();
        if (!out) throw std::runtime_error("strategy write failed");
        states = strategy.emitted.size();
    }
    auto done = Clock::now();
    std::cout << (useTable ? "k3" : "baseline") << ','
              << profile << ',' << (candidate ? "candidate" : "unknown") << ','
              << search.expanded << ',' << search.used << ',' << search.hits << ','
              << search.exclusions << ',' << k3::excluded << ',' << states << ','
              << std::chrono::duration<double>(searched - start).count() << ','
              << std::chrono::duration<double>(done - searched).count() << '\n';
    return candidate ? 0 : 2;
} catch (const std::exception &e) {
    std::cerr << e.what() << '\n';
    return 1;
}
