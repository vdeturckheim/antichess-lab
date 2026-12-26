# A Black winning strategy in the 22.Ng1 line

After 22.Ng1 Ba4 23.h4 Rf8 24.h5, **24...Rc8 wins for Black** conditional on the 1,587 listed fresh-clock WDL wins. The position after 24.h5 is `5r2/8/np2p3/7P/b3P3/8/6P1/6N1 b - - 0 24`. The verifier derives it from the standard initial position. The knight is on g1 and the e-pawn is on e4. This certificate makes no claim about other Black moves.

The shared strategy covers every White reply. Each row in `rc8.csv` begins after a White move and includes the resulting position. Expanded counts count each visit to shared subgraphs.

| White | Black | Expanded positions | Maximum plies |
|---|---|---:|---:|
| e5 | Rf8 | 34,647 | 40 |
| Ne2 | Rc3 | 7 | 6 |
| Nf3 | e5 | 7 | 6 |
| Nh3 | Nc7 | 31,126 | 50 |
| g3 | Nb4 | 3,380 | 32 |
| g4 | Rf8 | 1,456 | 28 |
| h6 | Nb4 | 7,066 | 24 |

The combined strategy starts after 24...Rc8 and visits 8,761 states, or 77,690 positions with expansion. The longest segment without a pawn move or capture is 21 plies. The longest line to a terminal or a fresh-clock WDL entry is 51 plies. This is an upper bound in the truncated strategy and does not measure distance to a terminal beyond an external entry.

## Reproduction

Run `bash verify.sh` in this directory using Bash, C++23, Cargo, curl and a SHA-256 utility. The script fetches 191 [Lichess giveaway and pawnless tables](https://tablebase.lichess.ovh/tables/antichess/) totaling 9,876,719,728 bytes into temporary storage. Set `ANTICHESS_TABLES` to an absolute path containing those files to reuse an existing local copy. Only the listed files are made visible to the probe. No table files are distributed.

The independent C++ checker enforces compulsory captures, en passant, all five promotion choices, non-royal kings, no castling and victory on having no pieces or no legal moves. The .cut file gives one UCI choice for each new Black decision, a dash for every new White decision with all replies followed in UCI order, and an asterisk for each table entry. Repeated identical positions reuse the same strategy. The checker rejects cycles, en passant repetition hazards, quiet runs reaching the 100-ply draw limit and any incoming edge to a table entry that fails to reset the clock. The independent Rust probe requires a strict win for Black at every table entry, rejecting cursed wins.
