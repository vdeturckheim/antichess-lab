# 12.e4 wins after 11...g5, conditional on public tablebases

The result applies to this antichess line.

1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxd2 6.Kxd2 Ne7 7.Qxc7 Nd7 8.Qxa7 Rxa7 9.b4 Rxa2 10.Rxa2 Ba6 11.bxa6 g5

White can play **12.e4**. The certificate covers all 21 legal Black replies. Seventeen strategies end entirely in terminal wins. Four rely on strict fresh-clock WDL wins. This establishes a White win at the indicated position subject to the correctness of the tables and probes. The result alone does not determine 1.c4, and no priority claim is made.

The hardest reply in this [certificate](results.csv) by number of distinct states is 12...f6. White plays 13.Nf3. One continuation is 13...e5 14.Nxg5 fxg5 15.Rg1 Kf7 16.Ra3 Ke6 17.Bb2. In particular, 16.Ra3 preserves a win where an earlier candidate strategy with 16.h4 reached draw leaves.

## What the counts mean

Each reply has a separately replayable strategy. Together they account for 564,021 states when counted separately, so a board shared between two strategies can count twice. Unfolding every continuation gives 358,000,477 nodes across the 21 strategies. The longest branch reaches a terminal or table leaf within 102 plies of the Black reply. None of these counts include a continuation inside a tablebase or establish an optimal distance. The 12...f6 strategy alone covers 322,992 states and 59,023 table leaves.

The verifier reconstructs the legal prefix from the initial board. The e3 en passant marker after the double push has no eligible Black capturer and is normalized away for repetition checks. A separate square-array move generator enforces mandatory captures, non-royal kings, five promotions and antichess terminal outcomes. Each compressed stream records a White move in UCI, a dash for all legal Black replies in sorted order, or an asterisk for a table lookup. Previously visited states share their continuations. Win replay rejects cycles, unsafe returns after losing en passant rights and quiet-clock violations.

A table leaf requires a pawn move or capture on the incoming edge. The independent Rust probe uses Shakmaty to check all 76,172 distinct table obligations. Every one must be a strict Win from White's perspective. Cursed wins, draws and losses fail.

## Reproduction

Run `bash proving-c4/e4win/verify.sh` from the repository root with Bash, xz, a C++23 compiler, a Rust 2024 toolchain, curl and SHA-256 utilities. The script downloads 969 files totaling 45,433,995,664 bytes from [Lichess antichess tablebases](https://tablebase.lichess.ovh/tables/antichess/) into a temporary directory by default. To use an existing cache run `ANTICHESS_TABLES=/absolute/path/to/tables bash proving-c4/e4win/verify.sh`. Both modes check SHA-256 fingerprints before probing. The package includes no external table files.

For a second move generator without downloading tables, run `bash proving-c4/e4win/cross-check.sh`. This compares each full legal move list from the C++ replay against Shakmaty in Rust. It checked 5,960,743 legal move entries across 564,021 state visits. The command checks the legal moves only. Use `verify.sh` for the complete result including the table lookups.
