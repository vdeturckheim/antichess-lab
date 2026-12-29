// Deterministic, target-directed proof reuse. A match merely suggests JSON.
// Each selected proof is checked from both legal opening histories.
#ifndef REUSE_EMBEDDED
#define REPLAY_SUBTREE
#define main independent_replay_cli
#include "tests/replay.cpp"
#undef main
#define main expand_cli
#include "bench/frontier/expand.cpp"
#undef main
#endif
#include <array>
#include <unordered_map>
#include <utility>

namespace {
using namespace std;
using Board = array<uint8_t, 65>;
Board shape(const Position& p) {
    Board b;
    copy_n(p.squares, 64, b.begin());
    b[64] = p.side;
    return b;
}
struct Hash {
    size_t operator()(const Board& b) const {
        return hash<string_view>{}({reinterpret_cast<const char*>(b.data()), b.size()});
    }
};

struct Prefix {
    Position board;
    int clock = 0;
    vector<Position> history;
    void fresh() const {
        for (const Position& ancestor : history)
            if (ancestor.side == board.side &&
                equal(ancestor.squares, ancestor.squares + 64, board.squares))
                throw runtime_error("repeated position on path");
    }
    explicit Prefix(string_view key) {
        if (!key.starts_with('x')) throw runtime_error("expected x then concatenated UCI moves");
        key.remove_prefix(1);
        static const Position initial = parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1");
        board = initial;
        while (!key.empty()) {
            if (history.size() >= 512 || clock >= 99)
                throw runtime_error("draw or depth risk in prefix");
            fresh();
            bool opponent = false;
            for (auto pc : board.squares)
                if (pc && color(pc) != board.side) opponent = true;
            if (!opponent) throw runtime_error("move after terminal position");
            auto moves = legal(board);
            int found = -1;
            for (int j = 0; j < moves.count; ++j) {
                auto m = moves.items[j];
                if (key.size() >= 4 && key[0] == 'a' + m.from % 8 && key[1] == '1' + m.from / 8 &&
                    key[2] == 'a' + m.to % 8 && key[3] == '1' + m.to / 8 &&
                    key.starts_with(Replay::uci(m))) {
                    found = j;
                    break;
                }
            }
            if (found < 0) throw runtime_error("illegal move on opening path");
            auto m = moves.items[found];
            history.push_back(board);
            clock = kind(board.squares[m.from]) == Pawn || board.squares[m.to] ? 0 : clock + 1;
            board = play(board, m);
            key.remove_prefix(m.promotion ? 5 : 4);
        }
        fresh();
        if (clock >= 99 && legal(board).count) throw runtime_error("draw risk at target");
    }
    void check(string_view proof, bool collect) const;
    string notation() const {
        return fen(board, clock, 1 + static_cast<int>(history.size()/2));
    }
};

struct Target {string key, proof;};
struct Candidate {size_t target; string_view json;};
vector<Target> targets;
unordered_map<Board, vector<size_t>, Hash> wanted;
// Views into a single source row. Nothing is accepted until the entire row passes.
vector<Candidate> pending;
size_t visits = 0, rejected = 0, accepted = 0;
void propose(const Position& p, string_view proof, bool) {
    ++visits;
    auto it = wanted.find(shape(p));
    if (it != wanted.end())
        for (size_t i : it->second) pending.push_back({i, proof});
}
void Prefix::check(string_view proof, bool collect) const {
    Replay replay{proof, history};
    if (collect) replay.visitSubtree = propose;
    replay.check(board, clock);
    if (!replay.json.empty()) throw runtime_error("trailing proof bytes");
}

template <class Process>
size_t rows(const string& path, Process process) {
    ifstream file;
    if (path != "-") file.open(path);
    istream& in = path == "-" ? cin : file;
    if (!in) throw runtime_error("cannot open " + path);
    size_t n = 0;
    string line;
    while (getline(in, line)) {
        ++n;
        try {
            auto i = line.find('\t');
            if (i == string::npos || line.find('\t', i+1) != string::npos || i+1 == line.size())
                throw runtime_error("expected two TSV fields");
            process(line.substr(0, i), string_view(line).substr(i+1));
        } catch (const runtime_error& e) {
            throw runtime_error(path + " row " + to_string(n) + " " + e.what());
        }
    }
    if (!in.eof()) throw runtime_error("input read error");
    return n;
}
void indexTargets(const string& path) {
    rows(path, [](string key, string_view declared) {
        Prefix dst(key);
        if (dst.notation() != declared) throw runtime_error("target FEN does not match path");
        auto& ids = wanted[shape(dst.board)];
        for (size_t i : ids) if (targets[i].key == key) return;
        ids.push_back(targets.size());
        targets.push_back({move(key), {}});
    });
}
size_t collectMatches(const string& path) {
    return rows(path, [](const string& key, string_view proof) {
        pending.clear();
        Prefix(key).check(proof, true);
        for (auto [id, candidate] : pending) {
            auto& t = targets[id];
            if (!t.proof.empty() &&
                (candidate.size() > t.proof.size() ||
                 (candidate.size() == t.proof.size() && candidate >= t.proof))) continue;
            try {
                Prefix(t.key).check(candidate, false);
            } catch (const runtime_error&) {
                ++rejected;
                continue;
            }
            if (t.proof.empty()) ++accepted;
            t.proof = candidate;
        }
    });
}
} // namespace

#ifndef REUSE_EMBEDDED
int main(int argc, char** argv) try {
    if (argc != 3 || (string_view(argv[1]) == "-" && string_view(argv[2]) == "-"))
        throw runtime_error("usage: graft proven.tsv targets.tsv > candidates.tsv");
    indexTargets(argv[2]);
    size_t sources = collectMatches(argv[1]);
    for (const auto& t : targets)
        if (!t.proof.empty()) cout << t.key << '\t' << t.proof << '\n';
    cerr << "sources=" << sources << " nodes=" << visits << " targets=" << targets.size()
         << " hits=" << accepted << " rejected=" << rejected << '\n';
    return cout.flush() ? 0 : 1;
} catch (const std::exception& e) {
    std::cerr << e.what() << '\n';
    return 1;
}
#endif
