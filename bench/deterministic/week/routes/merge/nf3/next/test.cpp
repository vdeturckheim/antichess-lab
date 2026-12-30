// This history first passes through 16.Bg2 Kb7.
// The candidate 18...Kb7 recreates the board and turn after 16...Kb7.
#define SPLIT_LIBRARY
#include "split.cpp"

int main(int argc, char** argv) try {
    if (argc != 2) throw std::runtime_error("expected full history");
    auto expect = [](bool condition) {
        if (!condition) throw std::runtime_error("prefix guard regression");
    };
    Replay history{{}, {}};
    auto root = follow(argv[1], history);
    const Board here(root.board);
    Compact c(32, 3, 5, 0);
    c.remember(history.path, here);
    expect(!c.earlier(here));
    bool cycle = false, alternative = false;
    auto moves = legal(root.board);
    for (int i = 0; i < moves.count; ++i) {
        auto m = moves.items[i];
        const auto next = here.after(m);
        const auto code = uci(m);
        if (code == "c8b7") {
            cycle = true;
            expect(c.earlier(next));
            auto flipped = next;
            flipped.turn ^= 1;
            expect(!c.earlier(flipped));
        }
        if (code == "a7a6") {
            alternative = true;
            expect(!c.earlier(next));
            auto forward = history.path;
            forward.push_back(root.board);
            c.remember(forward, next);
            expect(c.prefix.empty());
            c.remember(history.path, here);
        }
    }
    expect(cycle && alternative);

    // Same squares and turn, but one board has a compulsory EP capture.
    // The no-capture double-step marker also counts for this search guard.
    for (const char* fen : {"8/8/8/3pP3/8/8/8/8 w - d6 0 2",
                            "8/8/8/3p4/8/8/P7/8 w - d6 0 2"}) {
        const auto pos = parse(fen);
        Board b(pos);
        expect(b.ep >= 0);
        c.remember({pos}, b);
        expect(c.earlier(b));
        b.ep = -1;
        expect(!c.earlier(b));
    }
    std::cout << "PASS prefix repeat, side, pawn reset, en passant\n";
} catch (const std::exception& e) {
    std::cerr << e.what() << '\n';
    return 1;
}
