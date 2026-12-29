// Two-ply planning for a win by the mover at each supplied root.
// Re-evaluate complete paths even for choices whose board matches elsewhere.
#define ANTICHESS_CHECK_LIBRARY
#include "check.cpp"
#include <fstream>
#include <map>
#include <set>
#include <tuple>

namespace {
struct Route {
    string key;
    bool unsafe = false;
    std::vector<string> replies;
};
struct Item {
    string root, child, task;
    size_t known, missing;
    bool hinted;
    auto priority() const {
        return std::tuple{missing, known == 0, !hinted, root, child, task};
    }
};
using Routes = std::map<string, std::vector<Route>>;
std::map<string, string> positions;
std::map<string, int> signs;
std::map<string, string> hints;

std::vector<string> children(const string& key) {
    Replay r{{}, {}};
    auto s = follow(key, r);
    positions[key] = fen(s.board, s.clock, s.fullmove);
    bool opponent = false;
    for (auto pc : s.board.squares)
        if (pc && color(pc) != s.board.side) opponent = true;
    const auto moves = legal(s.board);
    if (!opponent || !moves.count) {
        signs[key] = opponent ? 1 : -1;
        return {};
    }
    std::vector<string> out;
    for (int i = 0; i < moves.count; ++i)
        out.push_back(key + Replay::uci(moves.items[i]));
    return out;
}

bool risk(const runtime_error& e) {
    return string_view(e.what()) == "prefix repetition" ||
           string_view(e.what()) == "prefix draw risk" ||
           string_view(e.what()) == "prefix too deep";
}

void evidence(const char *path) {
    std::ifstream in(path);
    string row;
    while (std::getline(in, row)) {
        auto tab = row.find('\t');
        if (tab == row.npos) throw runtime_error("malformed proof row");
        auto key = row.substr(0, tab);
        Replay r{string_view(row).substr(tab+1), {}};
        auto s = follow(key, r);
        int result = r.check(s.board, s.clock) ? 1 : -1;
        if (!r.json.empty()) throw runtime_error("trailing proof data");
        if (signs[key] && signs[key] != result) throw runtime_error("conflicting evidence");
        signs[key] = result;
    }
    if (!in.eof() || in.bad()) throw runtime_error("cannot read proofs");
}
} // namespace

int main(int argc, char** argv) try {
    if (argc < 2 || argc > 4)
        throw runtime_error("usage: frontier roots.txt [proofs.tsv [hints.tsv]]");
    std::ifstream in(argv[1]);
    string key;
    Routes routes;
    std::set<string> legalHints;
    while (std::getline(in, key)) {
        if (routes.contains(key)) throw runtime_error("duplicate root");
        auto& choices = routes[key];
        for (auto& child : children(key)) {
            legalHints.insert(child);
            Route branch{child, false, {}};
            try {
                branch.replies = children(child);
            } catch (const runtime_error& e) {
                if (!risk(e)) throw;
                continue;
            }
            for (auto& reply : branch.replies) {
                try {
                    // Record terminals and exclude unsafe histories from work.
                    children(reply);
                } catch (const runtime_error& e) {
                    if (!risk(e)) throw;
                    branch.unsafe = true;
                }
            }
            choices.push_back(std::move(branch));
        }
    }
    if (!in.eof() || in.bad() || routes.empty()) throw runtime_error("invalid roots file");
    if (argc == 2) {
        for (auto& [k, f] : positions) std::cout << k << '\t' << f << '\n';
        return std::cout.flush() ? 0 : 1;
    }
    evidence(argv[2]);
    if (argc == 4) {
        std::ifstream file(argv[3]);
        string row;
        while (std::getline(file, row)) {
            auto a = row.find('\t'), b = row.rfind('\t');
            if (a == b) throw runtime_error("malformed hint");
            auto root = row.substr(0, a), move = row.substr(b+1);
            if (!routes.contains(root) || hints.contains(root) ||
                positions.at(root) != row.substr(a+1, b-a-1) ||
                (move != "-" && !legalHints.contains(root+move)))
                throw runtime_error("invalid hint");
            hints[root] = root + move;
        }
        if (!file.eof() || file.bad()) throw runtime_error("cannot read hints");
    }
    std::vector<Item> queue;
    for (auto& [root, choices] : routes) {
        if (signs[root]) continue;
        std::vector<Item> next;
        bool done = false;
        for (auto& route : choices) {
            if (signs[route.key] == -1) { done = true; break; }
            if (route.unsafe || signs[route.key] == 1) continue;
            bool blocked = false;
            std::vector<string> todo;
            for (auto& reply : route.replies) {
                if (signs[reply] < 0) { blocked = true; break; }
                if (!signs[reply]) todo.push_back(reply);
            }
            if (blocked) continue;
            if (todo.empty()) { done = true; break; }
            for (auto& task : todo)
                next.push_back({root, route.key, task, route.replies.size()-todo.size(),
                                todo.size(), hints[root] == route.key});
        }
        if (!done) queue.insert(queue.end(), next.begin(), next.end());
    }
    std::sort(queue.begin(), queue.end(), [](auto& a, auto& b){
        return a.priority() < b.priority();
    });
    for (auto& item : queue)
        std::cout << item.task << '\t' << item.root << '\t' << item.child << '\t'
                  << item.known << '\t' << item.missing << '\t' << item.hinted << '\n';
    return std::cout.flush() ? 0 : 1;
} catch (const std::exception& e) {
    std::cerr << e.what() << '\n';
    return 1;
}
