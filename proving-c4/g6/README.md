# Three checks in the 11...g6 line

The common prefix in antichess is 1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxd2 6.Kxd2 Ne7 7.Qxc7 Nd7 8.Qxa7 Rxa7 9.b4 Rxa2 10.Rxa2 Ba6 11.bxa6 g6. The [paths](paths) file specifies a winning color followed by UCI moves from that position.

| Continuation | Verified outcome | States |
|---|---|---:|
| 12.e4 Nf5 13.exf5 Bb4 | White wins conditional on WDL | 6,006 |
| 12.e4 Nc5 13.bxc5 Nd5 14.exd5 Bxc5 15.dxe6 Bxf2 16.exf7 Bxg1 17.fxe8=Q Rxe8 | Black wins without table lookups | 8 |
| 12.e4 Nd5 13.exd5 Bb4 14.dxe6 Bxd2 15.exd7 Kxd7 | Black wins without table lookups | 124 |

The first strategy chooses 14.fxg6 and meets 14...Bxd2 with **15.gxh7**. The last two certificates refute specific White choices. Other choices remain possible before those positions. These checks alone do not settle 11...g6 or 1.c4.

## Reproduction

Run `bash verify.sh` from this directory with a C++23 compiler, Rust 2024, xz, curl and SHA-256 utilities. By default it fetches 189 files totaling 11,166,809,872 bytes from [Lichess antichess tables](https://tablebase.lichess.ovh/tables/antichess/) into temporary storage. To reuse existing tables run `ANTICHESS_TABLES=/absolute/path/to/tables bash verify.sh`. No third-party table files are bundled.

The independent square-array replay starts at the initial board, checks the specified path and generates all legal opposing replies. Each compressed depth-first stream uses UCI for chosen moves, a dash for all opposing replies in sorted order and an asterisk for a fresh-clock WDL leaf. Repeated states reuse previously verified continuations. Cycles, unsafe quiet lengths and repetitions after loss of en passant rights are rejected. The Rust probe checks SHA-256-pinned data with Shakmaty. The first certificate uses 1,403 distinct table positions, all strict Win for White. Its conclusion assumes correct WDL data and probes. The last two certificates reach terminal states without external data.
