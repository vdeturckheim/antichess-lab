// Standalone opening replay. Use only the independent 64-square rules,
// never search state, cached outcomes or a supplied FEN.
#define main certificate_cli
#include "../../tests/replay.cpp"
#undef main
#define main expand_cli
#include "../frontier/expand.cpp"
#undef main

#include <sstream>
#include <string_view>
#include <unordered_set>

namespace {
using namespace anti;
using std::runtime_error;
using std::string;
using std::string_view;

struct Start {
    Position board = parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1");
    int clock = 0;
    int fullmove = 1;
};

Start follow(string_view key, Replay& replay) {
    if (!key.starts_with('x')) throw runtime_error("missing x prefix");
    key.remove_prefix(1);
    Start s;
    for (;;) {
        if (replay.path.size() > 512) throw runtime_error("prefix too deep");
        bool opponent = false;
        for (auto pc : s.board.squares)
            if (pc && color(pc) != s.board.side) opponent = true;
        const auto moves = legal(s.board);
        if (!opponent || !moves.count) {
            if (!key.empty()) throw runtime_error("move after terminal position");
            return s;
        }
        // Replay checks the subtree. Apply the same draw rules to every
        // nonterminal position visited on the way to its root.
        if (s.clock >= 99) throw runtime_error("prefix draw risk");
        for (const auto& p : replay.path)
            if (p.side == s.board.side &&
                std::equal(p.squares, p.squares + 64, s.board.squares))
                throw runtime_error("prefix repetition");
        if (key.empty()) return s;

        Move selected{};
        size_t width = 0;
        for (int i = 0; i < moves.count; ++i) {
            auto text = Replay::uci(moves.items[i]);
            if (key.starts_with(text)) {
                if (width) throw runtime_error("ambiguous prefix move");
                selected = moves.items[i];
                width = text.size();
            }
        }
        if (!width) throw runtime_error("illegal or truncated prefix move");
        key.remove_prefix(width);
        replay.path.push_back(s.board);
        s.clock = kind(s.board.squares[selected.from]) == Pawn ||
                  s.board.squares[selected.to] ? 0 : s.clock + 1;
        s.fullmove += s.board.side;
        s.board = play(s.board, selected);
    }
}
} // namespace

#ifndef ANTICHESS_CHECK_LIBRARY
int main(int argc, char** argv) {
    const bool positions = argc == 2 && std::string_view(argv[1]) == "--positions";
    if (argc != 1 && !positions) {
        std::cerr << "usage: check [--positions]\n";
        return 2;
    }
    std::ios::sync_with_stdio(false);
    std::cin.tie(nullptr);
    size_t row = 0;
    try {
        std::unordered_set<std::string> keys;
        std::ostringstream result;
        std::string line;
        while (std::getline(std::cin, line)) {
            ++row;
            std::string_view input = line;
            const auto tab = input.find('\t');
            if (positions != (tab == input.npos))
                throw std::runtime_error("wrong number of fields");
            const auto key = input.substr(0, tab);
            if (!keys.emplace(key).second) throw std::runtime_error("duplicate key");
            Replay r{positions ? std::string_view{} : input.substr(tab + 1), {}};
            auto root = follow(key, r);
            result << key << '\t';
            if (positions) {
                result << fen(root.board, root.clock, root.fullmove) << '\n';
            } else {
                const bool win = r.check(root.board, root.clock);
                if (!r.json.empty()) throw std::runtime_error("trailing certificate bytes");
                result << (win ? 1 : -1) << '\t' << r.nodes << '\n';
            }
        }
        if (!std::cin.eof() || std::cin.bad()) throw std::runtime_error("input failure");
        if (!row) throw std::runtime_error("empty input");
        if (!result || !(std::cout << result.view() << std::flush))
            throw std::runtime_error("output failure");
        return 0;
    } catch (const std::exception& e) {
        std::cerr << "row " << row << ' ' << e.what() << '\n';
        return 1;
    }
}
#endif
