// Optional reconstruction of the one-bishop stream from the small stem.
// None of these preferences is part of the verification argument.
#define USE_BITS
#define HOLD_LIBRARY
#include "hold.cpp"

int main(int argc, char** argv) try {
    using material::ensure;
    ensure(argc == 3);
    hold::Stem stem{ifstream(argv[2])};
    stem.walk(string(argv[1]) + "f1e2");
    ensure(stem.in.get() == EOF && !stem.in.bad());
    constexpr Bits file = 0x0202020202020202ULL;
    deque<Board> queue;
    unordered_set<string> seen;
    auto add = [&](const Board& b) {
        if (!b.side[1] || !(b.side[0] & b.pieces[Pawn] & file)) return;
        if (seen.insert(hold::identity(b)).second) queue.push_back(b);
    };
    for (const auto& key : stem.endings) add(hold::start(key));
    while (!queue.empty()) {
        ensure(seen.size() <= 2000000);
        Board b = queue.front();
        queue.pop_front();
        auto options = hold::movesOf(b);
        sort(options.begin(), options.end(), [](Move a, Move b) { return uci(a) < uci(b); });
        if (options.empty()) {
            ensure(b.turn);
            continue;
        }
        if (!b.turn) {
            for (Move m : options) add(b.after(m));
            continue;
        }
        int best = -100000, choice = -1;
        for (int i = 0; i < int(options.size()); ++i) {
            auto m = options[i];
            Board c = b.after(m);
            auto replies = hold::movesOf(c);
            if (replies.empty()) continue;
            int score = -3 * int(replies.size());
            if (!(c.side[0] & c.pieces[Pawn] & file)) score += 10000;
            if (c.side[1] & bit(replies[0].to)) score += 10000;
            if (seen.contains(hold::identity(c))) score += 1000;
            if (m.to % 8 == 1) score += 20;
            int pawnRank = low(b.side[0] & b.pieces[Pawn] & file) / 8;
            score -= 10 * abs(int(m.to)/8 - pawnRank);
            if (m.to == 57) score -= 200; // Be wary of blocking b7.
            if (score > best) {
                choice = i;
                best = score;
            }
        }
        ensure(choice >= 0);
        cout.put(char(choice));
        add(b.after(options[choice]));
    }
    return !cout.flush();
} catch (const exception& e) {
    cerr << e.what() << '\n';
    return 1;
}
