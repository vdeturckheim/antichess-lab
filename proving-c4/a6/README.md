# Twelve replies to 12.Rxb2

**Later result.** [The combined replay](../qxa2/) proves a White win after 5...Qxa2 under the public giveaway tables. The original checkpoint follows.

White can force a win after 12...a6 in the following antichess line. The package also proves White wins against ten other replies and 12...e5. **12...a5 remains unproved here.** None of these certificates establishes the value of 12.Rxb2 or 1.c4.

```
1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5
5.Qc2 Qxa2 6.Rxa2 Bc5 7.Qxh7 Bxf2 8.Qxg7 Bxe1
9.Qxh8 Bxd2 10.Qxg8 Bxc1 11.Qxe8 Bxb2 12.Rxb2 a6

rnb1Q3/2p2p2/p3p3/1P6/8/8/1R2P1PP/5BNR w - - 0 13
```

The winning line begins 13.Qxc8 axb5 14.Qxb8 Rxb8 15.Rxb5 Rxb5 16.h4. The certificate covers every legal Black reply to White's strategy from the displayed FEN. Its 53,185 White choices yield a replay graph of 104,528 distinct states. Counting each repeated subtree separately gives 895,860,612,207 nodes including the root and terminals. This measures the strategy, not search work. White finishes within 126 plies. The longest run without a pawn move or capture is 56 plies. These are bounds for this strategy. No optimality or historical novelty claim is implied.

## Verify

Run `bash proving-c4/a6/verify.sh` from the repository root with a C++23 compiler. No solver, tablebase or GPU is required. The script compiles the self-contained square-array verifier, checks the prefix from the initial position, enumerates all thirteen legal replies, replays twelve streams and compares every count to [results.csv](results.csv).

The verifier derives from this repository's `src/antichess.hpp`, `src/fen.hpp` and `bench/hard-search/check-dag.cpp`, specialized for White. It tracks the exact number of consecutive quiet plies, excluding the next zeroing move. The game uses mandatory captures, non-royal kings, king promotions and victory by losing all pieces or having no legal move. Castling is disabled. It rejects cycles, checks reversible returns after en passant rights expire, and rejects any run reaching 100 quiet plies. The prefix ends with a capture, so earlier boards cannot recur.

Each .dag is a plain-text stream. Read one UCI move per newly visited nonterminal White state in depth-first order. At Black states visit every legal move in lexicographic UCI order. Reuse completed states by board, side and en passant square. The replay computes terminal outcomes directly and requires exact stream exhaustion.
