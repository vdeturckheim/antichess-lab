# White strategy after 11...f5 12.a7

The line begins 1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxd2 6.Kxd2 Ne7 7.Qxc7 Nbd7 8.Qxa7 Rxa7 9.b4 Rxa2 10.Rxa2 Ba6 11.bxa6 f5 12.a7. It is White's task to cover every Black reply.

**All 19 replies are covered conditional on the public antichess WDL tables.** After 12...f4 13.a8=K, the checker covers all 20 defenses. The final two, ...f3 and ...Nf6, use 26,884 distinct table exits. This closes one defense on the specified line. The outcome of 1.c4 remains unresolved in this campaign.

Run `bash proving-c4/f5/complete.sh` from the repository root with C++23, Rust 2024 and Cargo, xz, curl and SHA-256 utilities. Set `ANTICHESS_TABLES` to an absolute directory containing the 771 files in [the manifest](finish/SHA256SUMS). Otherwise the verifier downloads about 44 GB from [Lichess](https://tablebase.lichess.ovh/tables/antichess/) into temporary storage. It replays from the initial board, compares the complete table frontier, checks file hashes and independently probes the exits with Shakmaty. See [replay counts](finish/results.csv).

## Earlier table-free checkpoint

**18 of 19 replies have complete finite White wins.** Twelve were in the earlier bGraphH39 archive. Replaying and extending that work added ...h6, ...Nb8, ...g5, ...Rg8 and ...g6. The last uses a king promotion. The 12...Kd8 branch now closes with 13.a8=K. Only 12...f4 remains. After 13.a8=K on that line, 18 of 20 replies have White strategies. The older partial breakdown after 12...Kd8 is retained for comparison, separate from its full proof.

Run this directory's `verify.sh` from the repository root. The program plays the opening from the standard start with antichess legality, generates all defenses and replays each provided strategy using the independent array-board checker specialized for White. No tablebase, opening book or search engine is needed for verification. Filenames concatenate UCI moves from the position after 12.a7. Each successful row of `results.csv` lists the path, winning color, expanded nodes, distinct positions, White choices, height in plies and longest quiet span.

The CPU search used the White specialization in `bench/knight/white-dag.sh`, with REPACK=1, DAG_ONLY=1, RESET_LAYER=1, TARGET_COLOR=white and fresh strategy files. The search budget is in node slots. With columns (slots, bits, scale, slack, MOVE_ORDER, DISCOUNT, BLACK_DEPTH, CLOSED_BITS), ...h6 came from (26000000,21,6,2,89,2,24,19). ...Nb8, ...g5 and ...Rg8 used (118000000,23,7,1,217,1,26,21). ...g6 a7a8k used (1300000,19,6,1,62,1,24,17), followed by a White join. The deeper partial searches used (2650000,19,6,2,741,2,24,17) with a local search index built from 27,102 previously verified in-house White strategies. That transient accelerator is excluded. The evidence supports replay of the finite strategies, with no claim to exact replication of indexed searches, minimality or novelty.
