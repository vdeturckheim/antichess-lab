# A Black winning reply to 15.Re2

From the position after 14...a4, **15.Re2 a3 wins for Black**, conditional on the 3,075 fresh-clock wins listed in `frontier.tsv`. The C++ checker derives `rnb5/2p5/4p3/1P6/p3P3/8/1R4PP/5BNR w - - 0 15` from the standard initial position and replays the strategy starting immediately after White's move. This certificate makes no claim about the other 19 White moves.

The proof has 36,799 distinct states or 65,979 positions counting repeated subgraphs in full. The longest path to a terminal or a table entry has 54 plies. The longest quiet segment is eight plies. The path lengths exclude play beyond external table entries.

## Reproduction

Run `bash verify.sh` in this directory using Bash, C++23, Cargo, curl and a SHA-256 utility. The script fetches 259 [Lichess giveaway and pawnless tables](https://tablebase.lichess.ovh/tables/antichess/) totaling 11,811,157,232 bytes into temporary storage. Set `ANTICHESS_TABLES` to an absolute path containing those files to reuse an existing local copy. Only the listed files are made visible to the probe. No table files are distributed.

The independent C++ checker enforces compulsory captures, en passant, all five promotion choices, non-royal kings, no castling and victory on having no pieces or no legal moves. The .cut file gives one UCI choice for each new Black decision, a dash for every new White decision with all replies followed in UCI order, and an asterisk for each table entry. Repeated identical positions reuse the same strategy. The checker rejects cycles, en passant repetition hazards, quiet runs reaching the 100-ply draw limit and any incoming edge to a table entry that fails to reset the clock. The independent Rust probe requires a strict win for Black at every table entry, rejecting cursed wins.
