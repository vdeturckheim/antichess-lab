// Extract a strategy from the shared DFPN graph. The output remains
// a candidate until both independent DAG verifiers accept its full prefix.
#include <chrono>

static unsigned pilot_limit;
// A safety seed can end on a neutral hint. Only the dedicated proposal
// binary has this option. It is never used by the winning stream driver.
#ifdef PILOT_POLICY
static constexpr bool policySeed = true;
#else
static constexpr bool policySeed = false;
#endif
#define SPLIT_LIBRARY
#include "shared.cpp"
#include <queue>
#include <unordered_map>
#include <unordered_set>

namespace {
struct Extract {
    Compact& search;
    struct Edge { U index; Move move; };
    struct Vertex {
        bool choiceNode = false, solved = false;
        U left = 0;
        std::vector<Edge> edges, parents;
        Move choice{};
    };
    std::unordered_map<std::string,U> visited;
    std::unordered_set<U> slots;
    std::unordered_set<std::string> printed;
    std::vector<Vertex> nodes;
    size_t choices = 0;

    static std::string identity(const Position& b) {
        static_assert(sizeof b == 66);
        return std::string(reinterpret_cast<const char*>(&b), sizeof b);
    }

    // Drop an en passant square only when it offers no actual capture.
    // A harmless marker from a pawn double step must not conceal a cycle.
    static void normalize(Position& b) {
        if (b.ep < 0) return;
        auto list = legal(b);
        for (int i = 0; i < list.count; ++i) {
            auto m = list.items[i];
            if (m.to == b.ep && kind(b.squares[m.from]) == Pawn) return;
        }
        b.ep = -1;
    }

    // A transposed position can have more than one winning move across
    // occurrences. Keep all such moves until their exits are known.
    U graph(U ix, Position board, unsigned depth = 0) {
        if (depth > 512) throw std::runtime_error("too deep");
        if (search.tree[ix].pending == Compact::ref) ix = search.tree[ix].first;
        auto& n = search.tree[ix];
        if (!n.solved() || n.excluded() || bool(!n.pn) != (unsigned(board.side) == search.target))
            throw std::runtime_error("no usable strategy at node");
        normalize(board);
        auto [it, fresh] = visited.emplace(identity(board), nodes.size());
        U index = it->second;
        if (fresh) nodes.push_back(Vertex{.choiceNode = unsigned(board.side) == search.target});
        if (!n.first || !slots.insert(n.first).second) return index;
        for (U j = n.first; j; j = search.tree[j].next) {
            if (unsigned(board.side) == search.target && (search.tree[j].dn || search.tree[j].excluded())) continue;
            auto m = search.tree[j].get();
            U y = graph(j, play(board, m), depth + 1);
            bool seen = false;
            for (auto &e : nodes[index].edges) {
                if (!same(m, e.move)) continue;
                if (e.index != y) throw std::runtime_error("inconsistent child");
                seen = true;
            }
            if (!seen) {
                nodes[index].edges.push_back({y,m});
                nodes[y].parents.push_back({index,m});
            }
        }
        return index;
    }

    // A terminal or a proposed table exit starts at rank zero. The winner
    // needs one lower-ranked child. The opponent needs them all. The FIFO
    // gives the shortest maximum distance within this candidate graph.
    void reduce() {
        std::queue<U> queue;
        for (U i = 0; i < nodes.size(); ++i) {
            auto &v = nodes[i];
            v.left = v.edges.size();
            if (!v.left) {
                v.solved = true;
                queue.push(i);
            }
        }
        while (!queue.empty()) {
            U i = queue.front();
            queue.pop();
            for (auto p : nodes[i].parents) {
                auto &v = nodes[p.index];
                if (v.solved) continue;
                if (!v.choiceNode && --v.left) continue;
                v.choice = p.move;
                v.solved = true;
                queue.push(p.index);
            }
        }
    }

    // The verifier uses the original en passant markers in its move
    // stream, including those that were inert in the rank calculation.
    void write(U ix, Position b, std::string path, unsigned depth = 0) {
        if (depth > 512) throw std::runtime_error("deep strategy");
        if (!printed.insert(identity(b)).second) {
            // Preserve incoming moves even when every child transposes.
            std::cout << path << "\n";
            return;
        }
        auto &v = nodes[ix];
        if (!v.solved) throw std::runtime_error("unresolved strategy");
        if (v.edges.empty()) {
            std::cout << path << "\n";
            return;
        }
        std::sort(v.edges.begin(), v.edges.end(), [](Edge a, Edge b) {
            return uci(a.move) < uci(b.move);
        });
        if (v.choiceNode) {
            ++choices;
        }
        for (auto e : v.edges)
            if (!v.choiceNode || same(v.choice, e.move))
                write(e.index, play(b, e.move), path+uci(e.move), depth + 1);
    }
};
}

#include "limits.hpp"
int main(int argc, char **argv) try {
    if (argc != 6)
        throw std::runtime_error("usage: WDL=... pilot KEY PIECES SLOTS PROFILE SCALE");
    const std::string key(argv[1]);
    pilot_limit = number(argv[2], 3, 6);
    unsigned slots = number(argv[3], 1, 250000000);
    unsigned profile = number(argv[4], 0, 16);
    unsigned scale = number(argv[5], 0, 32);
    // A negative hint can stop an attempt earlier than a positive exit.
    // Neither is a proof. The final checkers use neither table.
    const char* limit = std::getenv("PILOT_PRUNE");
    if (limit) number(limit, pilot_limit, 6);
    if (!std::getenv("WDL") || setenv("WDL_PIECES", limit ? limit : argv[2], 1))
        throw std::runtime_error("WDL setup failed");
    Replay history{{}, {}};
    auto b = follow(key, history);
    Board root(b.board);
    unsigned side = pilotSide();
    if (unsigned(root.turn) != pilotTurn(side))
        throw std::runtime_error("history inconsistent with selected side and sign");
    using Clock = std::chrono::steady_clock;
    auto start = Clock::now();
    Compact search(slots, 22, scale, 0);
    search.cutoff = 90;
    search.profile = profile;
    search.target = side;
    search.filterBishops = !policySeed;
    search.visit(1, root, infinity, infinity, 0);
    std::cerr << search.tree[1].pn << '\t' << search.tree[1].dn
              << '\t' << search.expanded << '\t' << search.used << '\t'
              << search.reused << '\t' << wdl_filter::probes << '\t'
              << wdl_filter::known << '\n';
    Extract out{search};
    out.graph(1, b.board);
    out.reduce();
    out.write(0, b.board, key);
    auto us = std::chrono::duration_cast<std::chrono::microseconds>(Clock::now() - start);
    std::cerr << out.visited.size() << '\t' << out.choices << '\t' << us.count() << '\n';
    return !std::cout.flush();
} catch (const std::exception &e) {
    std::cerr << e.what() << '\n';
    return 1;
}
