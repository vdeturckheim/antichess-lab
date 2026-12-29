// The final certificate must stand on its own when fed back to ../check.
#define ANTICHESS_CHECK_LIBRARY
#include "../check.cpp"
#include <map>
#include <optional>
#include <set>
#include <tuple>

namespace {
struct Proof {
    bool win;
    size_t nodes;
    string json;
};

Proof verify(const string& key, string json) {
    Replay replay{json, {}};
    const auto root = follow(key, replay);
    const bool win = replay.check(root.board, root.clock);
    if (!replay.json.empty()) throw runtime_error("trailing certificate bytes");
    return {win, replay.nodes, std::move(json)};
}

using Store = std::map<string, Proof>;

void retain(Store& store, const string& key, Proof p) {
    auto [it, fresh] = store.try_emplace(key, std::move(p));
    if (fresh) return;
    auto& old = it->second;
    if (p.win != old.win) throw runtime_error("conflicting results");
    if (std::tie(p.nodes, p.json) < std::tie(old.nodes, old.json))
        old = std::move(p);
}

std::optional<Proof> compose(const string& key, const Store& store) {
    Replay history{{}, {}};
    const auto root = follow(key, history);
    const auto moves = anti::legal(root.board);
    bool opponent = false;
    for (auto pc : root.board.squares)
        if (pc && anti::color(pc) != root.board.side) opponent = true;
    if (!opponent || !moves.count)
        return verify(key, opponent ? R"({"outcome":"win","children":[]})"
                                    : R"({"outcome":"loss","children":[]})");

    // Key by full legal UCI move, including the king promotion suffix.
    std::map<string, const Proof*> children;
    string witness;
    size_t best = 0;
    for (int i = 0; i < moves.count; ++i) {
        const auto uci = Replay::uci(moves.items[i]);
        auto it = store.find(key + uci);
        if (it == store.end()) continue;
        const auto& child = it->second;
        children.emplace(uci, &child);
        if (!child.win && (witness.empty() ||
            std::tie(child.nodes, uci) < std::tie(best, witness))) {
            best = child.nodes;
            witness = uci;
        }
    }
    if (witness.empty() && children.size() != size_t(moves.count)) return {};
    string json = witness.empty() ? R"({"outcome":"loss","children":[)"
                                  : R"({"outcome":"win","children":[)";
    for (const auto& [move, child] : children) {
        if (!witness.empty() && move != witness) continue;
        if (json.back() != '[') json += ',';
        json += R"({"move":")" + move + R"(","proof":)";
        json += child->json;
        json += '}';
    }
    json += "]}";
    return verify(key, std::move(json));
}
} // namespace

#ifndef ANTICHESS_COMBINE_LIBRARY
int main(int argc, char** argv) try {
    if (argc != 3) throw runtime_error("usage: combine parents.txt proofs.tsv");
    std::ifstream targets(argv[1]), inputs(argv[2]);
    if (!targets || !inputs) throw runtime_error("cannot open input");
    std::set<string> parents, composed;
    string line;
    while (std::getline(targets, line)) parents.insert(line);
    if (!targets.eof() || targets.bad()) throw runtime_error("cannot read parents");

    Store store;
    while (std::getline(inputs, line)) {
        const auto tab = line.find('\t');
        if (tab == line.npos || !tab) throw runtime_error("malformed proof row");
        string key = line.substr(0, tab);
        auto p = verify(key, line.substr(tab + 1));
        const auto width = key.back() >= '1' && key.back() <= '8' ? 4u : 5u;
        if (parents.contains(key) ||
            (key.size() > width && parents.contains(key.substr(0, key.size() - width))))
            retain(store, key, std::move(p));
    }
    if (!inputs.eof() || inputs.bad()) throw runtime_error("cannot read proofs");

    // A child key always has its parent's key as a proper prefix. Reverse
    // lexical order puts descendants first, even when a promotion adds a byte.
    for (auto it = parents.rbegin(); it != parents.rend(); ++it) {
        if (auto result = compose(*it, store)) {
            retain(store, *it, std::move(*result));
            composed.insert(*it);
        }
    }
    for (const auto& key : composed)
        std::cout << key << '\t' << store.at(key).json << '\n';
    return std::cout.flush() ? 0 : 1;
} catch (const std::exception& e) {
    std::cerr << e.what() << '\n';
    return 1;
}
#endif
