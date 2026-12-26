# Six White wins after 14...a4

After 14...a4, **15.e5, 15.Be2, 15.Bd3, 15.g3, 15.g4 and 15.h4 each win for White**, conditional on the 12,976 distinct fresh-clock WDL wins listed in `frontier.tsv`. The checker derives `rnb5/2p5/4p3/1P6/p3P3/8/1R4PP/5BNR w - - 0 15` from the standard initial position. Each strategy starts immediately after the listed White move and covers every legal Black reply. This set makes no claim about other White moves.

The most compact of these six strategies is 15.e5 with 5,461 states, including 2,471 White decisions. Counting shared subgraphs on each visit gives 107,191 positions. Its longest line to a terminal or external entry has 81 plies. The longest consecutive quiet segment has 64 plies. See `results.csv` for all six. Lengths exclude play beyond an external entry.

## Reproduction

Run `bash verify.sh` in this directory using Bash, C++23, Cargo, curl and a SHA-256 utility. The script fetches 463 [Lichess giveaway and pawnless tables](https://tablebase.lichess.ovh/tables/antichess/) totaling 13,354,537,904 bytes into temporary storage. Set `ANTICHESS_TABLES` to an absolute path containing those files to reuse an existing local copy. Only the listed files are made visible to the probe. No table files are distributed.

The independent C++ checker enforces compulsory captures, en passant, all five promotion choices, non-royal kings, no castling and victory on having no pieces or no legal moves. The .cut file gives one UCI choice for each new White decision, a dash for every new Black decision with all replies followed in UCI order, and an asterisk for each table entry. Repeated identical positions reuse the same strategy. The checker rejects cycles, en passant repetition hazards, quiet runs reaching the 100-ply draw limit and any incoming edge to a table entry that fails to reset the clock. The independent Rust probe requires a strict win for White at every table entry, rejecting cursed wins.
