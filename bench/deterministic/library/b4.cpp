// Decode the project's complete 1.b4 strategy before selecting any subtree.
// Reuse its checked move stream and the existing finite JSON serializer.
#define main archive_cli
#include "../reuse/expand-book.cpp"
#undef main
#include <deque>

namespace {
struct Root {
    Position board;
    string key;
    uint64_t size;
};
constexpr uint64_t perTree = 100000;
constexpr uint64_t totalNodes = 500000;
constexpr size_t maxRows = 256;
constexpr size_t maxWalk = 100000;
} // namespace

int main(int argc, char** argv) try {
    if (argc != 2) throw runtime_error("usage: b4 uncompressed-strategy.dag");
    ifstream input(argv[1]);
    if (!input) throw runtime_error("missing 1.b4 strategy");
    Position b4 = parse("rnbqkbnr/pppppppp/8/8/1P6/8/P1PPPPPP/RNBQKBNR b - b3 0 1");
    cert::Replay book{input};
    auto stats = book.verify(b4, 0);
    if (stats.size != 558846056518ULL || book.states.size() != 6194494 ||
        book.choices != 2732232)
        throw runtime_error("unexpected b4-whole-tree strategy");
    cerr << "root\tsign\texpanded\tstates\tchoices\theight\tmax_quiet\n"
         << "xb2b4\t1\t" << stats.size << '\t' << book.states.size() << '\t'
         << book.choices << '\t' << stats.height << '\t' << book.maxQuiet << '\n';

    // Visit a state once. Stop descending as soon as its whole certificate
    // fits the per-tree budget. No missing child is pruned out of a proof.
    unordered_set<string> visited;
    deque<Root> frontier;
    vector<Root> roots;
    visited.insert(cert::identity(b4));
    frontier.push_back({b4, "xb2b4", stats.size});
    while (!frontier.empty() && visited.size() <= maxWalk) {
        auto root = move(frontier.front());
        frontier.pop_front();
        if (root.size <= perTree) {
            if (root.size > 1) roots.push_back(move(root));
            continue;
        }
        auto moves = legal(root.board);
        if (root.board.side) {
            moves.items[0] = book.states.at(cert::identity(root.board)).choice;
            moves.count = 1;
        }
        for (int i = 0; i < moves.count; ++i) {
            auto m = moves.items[i];
            auto child = play(root.board, m);
            auto id = cert::identity(child);
            if (!visited.insert(id).second) continue;
            frontier.push_back({child, root.key + cert::code(m), book.states.at(id).size});
            if (visited.size() >= maxWalk) break;
        }
        if (visited.size() >= maxWalk) break;
    }
    sort(roots.begin(), roots.end(), [](const Root& a,const Root& b) {
        if (a.key.size() != b.key.size()) return a.key.size() < b.key.size();
        if (a.size != b.size) return a.size > b.size;
        return a.key < b.key;
    });
    uint64_t count = 0;
    size_t rows = 0;
    for (const auto& root : roots) {
        if (rows == maxRows) break;
        if (root.size > totalNodes - count) continue;
        count += root.size;
        ++rows;
        cout << root.key << '\t';
        write(root.board, book);
        cout << '\n';
    }
    if (!rows || !cout.flush()) throw runtime_error("b4 export failure");
    return 0;
} catch(const exception& e) {
    cerr << e.what() << '\n';
    return 1;
}
