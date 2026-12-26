# Four remaining positions on a candidate 12.e3 strategy

After 1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxd2 6.Kxd2 Ne7 7.Qxc7 Nd7 8.Qxa7 Rxa7 9.b4 Rxa2 10.Rxa2 Ba6 11.bxa6 g5 12.e3, Black has 21 legal replies. This package gives White strategies to terminal victories on 17 and to victories conditional on public WDL tables on three more. The remaining reply is **12...Kd8**. The strategy for it reaches exactly four additional unresolved positions. Proving White wins at all four would complete this strategy, subject to the WDL data. A refutation at any of them would leave other White strategies to investigate.

## Where to continue

Follow 12...Kd8 13.f4 gxf4 14.exf4 Ne5 15.fxe5. The four gaps arise after either 15...Kc7 or 15...Kc8, then 16.Nh3 f5 (or f6) 17.exf6 Bg7 18.fxe7 and either 18...Bb2 or 18...Ba1. Capturing en passant after ...f5 gives exactly the same position as taking directly after ...f6. See [holes.fen](holes.fen). White must capture the bishop in each case. The halfmove clock is one. The preceding pawn capture and the next mandatory capture isolate each gap from earlier repetitions.

[results.csv](results.csv) counts each Black reply separately. The 12...Kd8 row covers 209,020 distinct states in that strategy, with 2,951,845,835 nodes if shared continuations are expanded each time they occur. The four open positions count as leaves. The listed 108 plies and longest quiet segment of 48 describe only the supplied portion. The label `incomplete` places no bound on the result. No opening outcome or novelty claim follows.

## Replay

Run `bash proving-c4/reduce4/verify.sh` from the repository root with Bash, xz, a C++23 compiler, a Rust 2024 toolchain, SHA-256 utilities and curl. By default it retrieves 883 files totaling 40,665,154,160 bytes from [Lichess antichess tablebases](https://tablebase.lichess.ovh/tables/antichess/) into a temporary directory. Reuse a populated cache with `ANTICHESS_TABLES=/absolute/path/to/tables bash proving-c4/reduce4/verify.sh`. The script verifies SHA-256 hashes before probing. This package includes no third-party table data.

The independent square-array replay starts from the initial position and generates all legal Black moves. It reads one UCI choice for White and a dash for each Black branch in sorted depth-first order, sharing already verified states. It rejects cycles, repeats after loss of en passant rights and clock violations. A question mark identifies one of the four listed positions. Replay checks the incoming clock, depth and capture obligation there. An asterisk is a table lookup only after a pawn move or capture. Rust with Shakmaty verifies that all 35,301 distinct table obligations return strict Win for White after a reset. Cursed wins and draws fail this test. All table-dependent claims assume the correctness of the referenced tables and probes.
