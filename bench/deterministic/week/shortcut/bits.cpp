// Independent replay of the compact tree dialect, using the native
// bitboard move generator. Read all positions from full opening keys.
#include "src/board.hpp"
#include "src/fen.hpp"
#include <algorithm>
#include <cstring>
#include <iostream>
#include <set>
#include <string_view>
#include <vector>

namespace {
using namespace anti;
using namespace std;
void require(bool ok) {
    if (!ok) throw runtime_error("invalid strategy, history or draw risk");
}
string uci(Move move) {
    string text{char('a' + move.from % 8), char('1' + move.from / 8),
                char('a' + move.to % 8), char('1' + move.to / 8)};
    if (move.promotion) text += " pnbrqk"[move.promotion];
    return text;
}

struct State {
    Board board;
    int quiet = 0;
    vector<Move> moves() const {
        MoveBuffer<MaxMoves> all;
        expand(board, tables, all);
        require(all.count <= MaxMoves);
        return {all.moves, all.moves + max(0, all.count)};
    }
    State after(Move m) const {
        bool reset = board.pieces[Pawn] & bit(m.from) ||
                     board.side[board.turn ^ 1] & bit(m.to);
        return {board.after(m), reset ? 0 : quiet + 1};
    }
};

struct Audit {
    string_view input;
    vector<Board> path;
    size_t nodes = 0;
    void push(const State &state) {
        require(state.quiet < 99 && path.size() < 512);
        for (const auto &prior : path) {
            if (prior.turn == state.board.turn &&
                !memcmp(prior.side, state.board.side, sizeof prior.side) &&
                !memcmp(prior.pieces, state.board.pieces, sizeof prior.pieces))
                throw runtime_error("repeated placement");
        }
        path.push_back(state.board);
    }
    State start(string_view key) {
        require(key.starts_with('x'));
        key.remove_prefix(1);
        State s{Board(parse("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1"))};
        while (!key.empty()) {
            auto moves = s.moves();
            auto found = find_if(moves.begin(), moves.end(),
                                 [&](Move m) { return key.starts_with(uci(m)); });
            require(found != moves.end());
            push(s);
            key.remove_prefix(uci(*found).size());
            s = s.after(*found);
        }
        return s;
    }
    void eat(string_view text) {
        require(input.starts_with(text));
        input.remove_prefix(text.size());
    }
    bool visit(const State &state) {
        ++nodes;
        eat(R"({"outcome":")");
        bool win = input.starts_with("win");
        eat(win ? "win" : "loss");
        eat(R"(","children":[)");
        auto legal = state.moves();
        if (legal.empty()) {
            // The player with no pieces or no move wins. If a move just
            // captured the opponent's final piece, that opponent wins.
            require(win == bool(state.board.side[state.board.turn ^ 1]));
        } else {
            push(state);
            const size_t count = win ? 1 : legal.size();
            for (size_t n = 0; n < count; ++n) {
                if (n) eat(",");
                eat(R"({"move":")");
                auto it = find_if(legal.begin(), legal.end(),
                                  [&](Move m) { return input.starts_with(uci(m)); });
                require(it != legal.end());
                eat(uci(*it));
                eat(R"(","proof":)");
                require(visit(state.after(*it)) != win);
                legal.erase(it);
                eat("}");
            }
            path.pop_back();
        }
        eat("]}");
        return win;
    }
};
} // namespace

#ifndef ANTICHESS_BITS_LIBRARY
int main() try {
    string line;
    set<string> seen;
    while (getline(cin, line)) {
        auto at = line.find('\t');
        require(at != string::npos);
        auto key = line.substr(0, at);
        require(seen.insert(key).second);
        Audit audit{string_view(line).substr(at + 1), {}};
        auto root = audit.start(key);
        bool win = audit.visit(root);
        require(audit.input.empty());
        cout << key << '\t' << (win ? 1 : -1) << '\t' << audit.nodes << '\n';
    }
    require(cin.eof() && !cin.bad() && !seen.empty() && cout.flush());
} catch (const std::exception &e) {
    std::cerr << e.what() << '\n';
    return 1;
}
#endif
