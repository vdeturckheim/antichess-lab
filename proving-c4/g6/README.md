# 11...g6 loses to 12.e4 under the public tablebases

The [combined verifier](cover.cpp) checks all 20 Black replies to 12.e4. It replays 36 terminal strategies from the [earlier archive](../../bench/knight/results/) and the three table-assisted strategies below. The [plan](plan) locates the older streams by UCI path. Every White move in the connecting tree resets the clock. For a reversible Black reply the checker retains the previous board for repetition checks. The combined table frontier must match the same 39,962 distinct strict White wins. This closes 11...g6 in the specified line. The value of 1.c4 remains open.

The common prefix in antichess is 1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxd2 6.Kxd2 Ne7 7.Qxc7 Nd7 8.Qxa7 Rxa7 9.b4 Rxa2 10.Rxa2 Ba6 11.bxa6 g6. Each entry in [paths](paths) gives a winning color followed by UCI moves from that position.

| Continuation | Verified result | States | WDL leaves |
|---|---|---:|---:|
| 12.e4 Nc5 13.bxc5 Nd5 14.exd5 Bxc5 | White wins conditional on WDL | 66,557 | 7,372 |
| 12.e4 Nf5 13.exf5 Bb4 | White wins conditional on WDL | 6,006 | 1,403 |
| 12.e4 Nd5 13.exd5 Bb4 | White wins conditional on WDL | 142,435 | 31,188 |
| 12.e4 Nc5 13.bxc5 Nd5 14.exd5 Bxc5 15.dxe6 Bxf2 16.exf7 Bxg1 17.fxe8=Q Rxe8 | Black wins to terminal positions | 8 | 0 |
| 12.e4 Nd5 13.exd5 Bb4 14.dxe6 Bxd2 15.exd7 Kxd7 | Black wins to terminal positions | 124 | 0 |

The first strategy chooses 15.dxe6. After 15...Bxf2 16.exf7 Bxg1 it uses **17.Rxg1**. In the second line White plays 14.fxg6 and answers 14...Bxd2 with **15.gxh7**. In the third line 14.dxe6 Bxd2 **15.Rxd2** fxe6 16.Rxd7 Kxd7 17.Ba3 preserves the win. The two Black strategies show why changing the queen promotion and the pawn capture matters.

These certificates cover specific branches of 12.e4. To infer a result for the whole position after 11...g6, separately verify all Black alternatives outside these branches.

## Reproduction

Run `bash verify.sh` from this directory with a C++23 compiler, Rust 2024, xz, curl and SHA-256 utilities. By default the script retrieves 807 files totaling 39,276,645,104 bytes from [Lichess antichess tables](https://tablebase.lichess.ovh/tables/antichess/) into temporary storage. To reuse existing files run `ANTICHESS_TABLES=/absolute/path/to/tables bash verify.sh`. Both modes verify SHA-256 fingerprints. This package contains no third-party table data.

The independent square-array replay plays each history from the initial position, checks that its last move resets the clock and covers every legal opposing reply. A depth-first stream uses UCI for selected moves, a dash for all opposing replies in sorted order and an asterisk for a fresh-clock WDL leaf. Shared states reuse their verified continuations. Cycles, unsafe quiet lengths and repetitions after loss of en passant rights fail verification.

One table position is shared across certificates. Rust with Shakmaty requires all 39,962 distinct probes to be strict Win for White. These three White results assume correct WDL data and probes. Both Black strategies reach terminal outcomes without tables.

Run `bash cross-check.sh` to compare every generated legal move list with Shakmaty independently of table data. The five strategies together use 215,130 states counted separately and 2,291,374 legal move entries. Use the full verifier for the WDL assertions.
