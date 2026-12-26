# A Black winning strategy after 23.e5

After 22.Ng3 Rf8 23.e5, **23...Ba4 wins for Black** conditional on the 597 listed fresh-clock WDL wins. The position after 23.e5 is `5r2/3b4/np2p3/4P3/8/6N1/6PP/8 b - - 0 23`. The verifier derives it from the standard initial position. This certificate makes no claim about other Black moves.

The shared strategy covers every White reply. The 24.h4 Rd8 line transposes into the corresponding 23.h4 Ba4 24.e5 Rd8 line after the double-step en passant square expires. No en passant capture is possible in either order. The strategy combines five terminal-only search fragments with three WDL-assisted ones. Each row in `ba4.csv` begins after a White move and includes the resulting position. Expanded counts count each visit to shared subgraphs.

| White | Black | Expanded positions | Maximum plies |
|---|---|---:|---:|
| Ne2 | Rf4 | 11 | 10 |
| Ne4 | Nc5 | 5,055 | 32 |
| Nf1 | Rf1 | 3,477 | 34 |
| Nf5 | Rf5 | 37,552 | 64 |
| Nh1 | b5 | 429 | 19 |
| Nh5 | Rf4 | 11 | 10 |
| h3 | Rf5 | 24 | 8 |
| h4 | Rd8 | 4,929 | 45 |

The combined strategy starts after 23...Ba4 and visits 6,632 states, or 51,489 positions with expansion. The longest segment without a pawn move or capture is 36 plies. The longest line to a terminal or a fresh-clock WDL entry is 65 plies. This is an upper bound in the truncated strategy and does not measure distance to a terminal beyond an external entry.

## Reproduction

Run `bash verify.sh` in this directory using Bash, C++23, Cargo, curl and a SHA-256 utility. The script fetches 145 [Lichess giveaway and pawnless tables](https://tablebase.lichess.ovh/tables/antichess/) totaling 7,951,755,024 bytes into temporary storage. Set `ANTICHESS_TABLES` to an absolute path containing those files to reuse an existing local copy. Only the listed files are made visible to the probe. No table files are distributed.

The independent C++ checker enforces compulsory captures, en passant, all five promotion choices, non-royal kings, no castling and victory on having no pieces or no legal moves. The .cut file gives one UCI choice for each new Black decision, a dash for every new White decision with all replies followed in UCI order, and an asterisk for each table entry. Repeated identical positions reuse the same strategy. The checker rejects cycles, en passant repetition hazards, quiet runs reaching the 100-ply draw limit and any incoming edge to a table entry that fails to reset the clock. The independent Rust probe requires a strict win for Black at every table entry, rejecting cursed wins.
