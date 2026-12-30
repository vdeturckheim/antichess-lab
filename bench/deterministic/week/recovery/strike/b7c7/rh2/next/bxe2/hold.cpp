// Check Black's safety after 14.Bxe2. Full opening replay first,
// followed by a finite closed set in the one-bishop subgame.
#include <deque>
#include <fstream>
#include <unordered_set>
#include "material.inc"

namespace hold {
using material::ensure;
using material::view;
#ifdef USE_BITS
using Pos = Board;
Pos start(const string& key) {
    Audit audit{{}, {}};
    return audit.start(key).board;
}
string identity(const Pos& b) {
    string v(65, '.');
    v[64] = b.turn;
    for (int i = 0; i < 64; ++i)
        for (int k = 1; k <= 6; ++k)
            if (b.pieces[k] & anti::bit(i))
                v[i] = (b.side[1] & anti::bit(i) ? " pnbrqk" : " PNBRQK")[k];
    return v;
}
vector<Move> movesOf(const Pos& b) { return State{b, 0}.moves(); }
Pos applyMove(const Pos& b, Move m) { return b.after(m); }
#else
using Pos = Position;
Pos start(const string& key) {
    Replay replay{{}, {}};
    return follow(key, replay).board;
}
string identity(const Pos& b) {
    string v(65, '.');
    v[64] = b.side;
    for (int i = 0; i < 64; ++i)
        if (auto pc = b.squares[i])
            v[i] = (color(pc) ? " pnbrqk" : " PNBRQK")[kind(pc)];
    return v;
}
vector<Move> movesOf(const Pos& b) {
    auto list = legal(b);
    return {list.items, list.items + list.count};
}
Pos applyMove(const Pos& b, Move m) { return play(b, m); }
string uci(Move m) { return Replay::uci(m); }
#endif

void afterPawn() {
    // The material proof next door also initializes the movement masks.
    material::lemma();
    // One surviving bishop has the opposite color from Black's bishop.
    // A missing b-pawn may have promoted to any of five pieces. The
    // a-pawn can remain on its file or promote as well. Each smaller
    // surviving inventory is included by the subset test in frozen().
    for (char a : string("PKQRBN"))
        for (char b : string("KQRBN"))
            for (int i = 0; i < 64; ++i)
                material::frozen(string("RBN") + a + b, material::square(i),
                                 material::needs['B'][i]);
    cerr << "Blocker tests including both promotion slots " << material::visits << '\n';
}

int shade(int i) { return (i % 8 + i / 8) % 2; }
void compare(const string& x, const string& y) {
    auto left = start(x), right = start(y);
    ensure(identity(left) == identity(right) && left.ep == right.ep);
#ifdef USE_BITS
    Audit a{{}, {}}, b{{}, {}};
    ensure(a.start(x).quiet == b.start(y).quiet);
#else
    Replay a{{}, {}}, b{{}, {}};
    ensure(follow(x, a).clock == follow(y, b).clock);
#endif
}

struct Stem {
    ifstream in;
    set<string> endings;
    size_t terminals = 0;
    void walk(const string& key) {
        ensure(key.size() < 512);
        auto v = view(key);
        ensure(v.board.find_first_of("KQRBNP") != string::npos);
        if (v.board.find_first_of("kqrbnp") == string::npos || v.moves.empty()) {
            ensure(v.black);
            ++terminals;
            return;
        }
        if (v.board.find_first_of("kqrnp") == string::npos &&
            count(v.board.begin(), v.board.end(), 'b') == 1) {
            string available = "RBNB";
            bool opposite = false, pawn[2]{};
            for (int i = 0; i < 64; ++i) {
                char c = v.board[i];
                if (c == '.' || c == 'b') continue;
                if (c == 'B' && shade(i) != shade(int(v.board.find('b'))))
                    opposite = true;
                if (c == 'P') {
                    ensure(i/8 > 0 && i/8 < 7 && i%8 < 2 && !pawn[i%8]);
                    pawn[i%8] = true;
                } else {
                    auto j = available.find(c);
                    ensure(j != string::npos);
                    available.erase(j, 1);
                }
            }
            ensure(opposite);
            endings.insert(key);
            return;
        }
        if (v.black) {
            string move;
            ensure(bool(getline(in, move)));
            ensure(find(v.moves.begin(), v.moves.end(), move) != v.moves.end());
            walk(key + move);
        } else {
            for (const auto& move : v.moves) walk(key + move);
        }
    }
};

void close(const set<string>& endings) {
    deque<Pos> q;
    unordered_set<string> seen;
    size_t choices = 0, covered = 0, direct = 0;
    auto add = [&](const Pos& b) {
        // No en passant capture is possible when Black has just a
        // bishop. Repetition and the move clock can only help safety.
        auto state = identity(b);
        if (state.find('b') == string::npos) {
            ensure(state[64]);
            ++direct;
            return;
        }
        bool hasB = false;
        for (int i = 9; i < 57; i += 8)
            if (state[i] == 'P') hasB = true;
        if (!hasB) {
            ++covered;
            return;
        }
        if (seen.insert(state).second) q.push_back(b);
    };
    for (const auto& key : endings) add(start(key));
    while (!q.empty()) {
        auto b = q.front();
        q.pop_front();
        auto moves = movesOf(b);
        bool black = identity(b)[64];
        if (moves.empty()) {
            ensure(black);
            ++direct;
            continue;
        }
        sort(moves.begin(), moves.end(), [](Move a, Move b) { return uci(a) < uci(b); });
        if (!black) {
            for (auto move : moves) add(applyMove(b, move));
        } else {
            int index = cin.get();
            ensure(index >= 0 && index < int(moves.size()));
            ++choices;
            add(applyMove(b, moves[index]));
        }
    }
    ensure(cin.get() == EOF && !cin.bad());
    cout << "visited " << seen.size() << " decisions " << choices
         << " covered " << covered << " direct " << direct << '\n';
}
}

#ifndef HOLD_LIBRARY
int main(int argc, char** argv) try {
    material::ensure(argc == 4);
    hold::afterPawn();
    hold::Stem stem{ifstream(argv[3])};
    string base = argv[1];
    hold::compare(base, argv[2]);
    material::ensure(base.ends_with("g8e7") && !material::view(base).black);
    stem.walk(base + "f1e2");
    material::ensure(stem.in.get() == EOF && !stem.in.bad() && !stem.endings.empty());
    cout << "initial terminals " << stem.terminals << " bishop " << stem.endings.size() << '\n';
    hold::close(stem.endings);
    return !cout.flush();
} catch (const exception& e) {
    cerr << e.what() << '\n';
    return 1;
}
#endif
