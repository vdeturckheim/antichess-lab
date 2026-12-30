// Extract a Black strategy from the shared DFPN graph. The output remains
// a candidate until both independent DAG verifiers accept its full prefix.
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
        bool black = false, solved = false;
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
        if (!n.solved() || n.excluded() || bool(!n.pn) != bool(board.side))
            throw std::runtime_error("no usable Black strategy at node");
        normalize(board);
        auto [it, fresh] = visited.emplace(identity(board), nodes.size());
        U index = it->second;
        if (fresh) nodes.push_back(Vertex{.black = bool(board.side)});
        if (!n.first || !slots.insert(n.first).second) return index;
        for (U j = n.first; j; j = search.tree[j].next) {
            if (board.side && (search.tree[j].dn || search.tree[j].excluded())) continue;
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

    // A terminal supplies a finite rank. Black needs any lower-ranked
    // successor, White needs every legal answer at a lower rank. The FIFO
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
                if (!v.black && --v.left) continue;
                v.choice = p.move;
                v.solved = true;
                queue.push(p.index);
            }
        }
    }

    // The verifier uses the original en passant markers in its move
    // stream, including those that were inert in the rank calculation.
    void write(U ix, Position b, unsigned depth = 0) {
        if (depth > 512) throw std::runtime_error("deep strategy");
        if (!printed.insert(identity(b)).second) return;
        auto &v = nodes[ix];
        if (!v.solved) throw std::runtime_error("unresolved strategy");
        if (v.edges.empty()) return;
        std::sort(v.edges.begin(), v.edges.end(), [](Edge a, Edge b) {
            return uci(a.move) < uci(b.move);
        });
        if (v.black) {
            std::cout << uci(v.choice) << '\n';
            ++choices;
        }
        for (auto e : v.edges)
            if (!v.black || same(v.choice, e.move))
                write(e.index, play(b, e.move), depth + 1);
    }
};
}

int main(int argc, char **argv) try {
    if (argc != 5) throw std::runtime_error("usage: rank KEY SLOTS PROFILE SCALE");
    const std::string key(argv[1]);
    Replay history{{}, {}};
    auto b = follow(key, history);
    auto slots = std::stoul(argv[2]), scale = std::stoul(argv[4]);
    if (!slots || slots > 250000000 || scale > 32)
        throw std::runtime_error("bad search limit");
    Compact search(slots, 22, scale, 0);
    search.cutoff = 90;
    search.profile = std::stoi(argv[3]);
    search.target = 1;
    search.filterBishops = true;
    search.visit(1, Board(b.board), infinity, infinity, 0);
    std::cerr << key << '\t' << search.tree[1].pn << '\t' << search.tree[1].dn
              << '\t' << search.expanded << '\t' << search.used << '\n';
    Extract out{search};
    out.graph(1, b.board);
    out.reduce();
    out.write(0, b.board);
    std::cerr << out.visited.size() << '\t' << out.choices << '\n';
    return !std::cout.flush();
} catch (const std::exception &e) {
    std::cerr << e.what() << '\n';
    return 1;
}
