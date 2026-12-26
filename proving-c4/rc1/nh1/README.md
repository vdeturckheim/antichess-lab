# 23.Nh1 loses to 23...Bb5

After [20.Nxc1](../), follow 20...Bd7 21.Ne2 Rc8 22.Ng3 Rf8 23.Nh1. Black wins from this position in antichess. The proof can now be checked offline.

```text
5r2/3b4/np2p3/8/4P3/8/6PP/7N b - - 6 23
```

This replaces an [earlier reduction](../conditional/leaves.txt) that assumed four public tablebase values. It leaves 23.e5 and 23.h4 unanswered after 22...Rf8. The opening 1.c4 is still unresolved. The table values were known. We claim no priority for discovering the wins.

## Replay the proof

Run from the repository root on Linux with Bash, xz, tar, GNU utilities and a C++23 compiler with unsigned 128-bit integers. Allow several GiB of available RAM.

```sh
bash proving-c4/rc1/nh1/verify.sh
```

No network, tablebase, CUDA or Rust installation is required. The [checker](check.cpp) enumerates the White replies after 23...Bb5. The [earlier streams](../proofs.list) cover six of the seven replies. A separate prefix check guards against returning to earlier boards after 24.Ng3. On 24.Nf2 Rxf2 the same collection covers 25.g3 and 25.g4. Against the remaining moves Black plays 25...Rxg2. Black offers the rook on the g-file and White must capture it.

| White moves 25 and 26 | Forced capture | Proof |
|---|---|---|
| e5 and h3 in either order | 27.hxg4 | [Seven smaller endings](../g4/) |
| e5 and h4 in either order | 27.hxg5 | [All five promotions](../promotions/) |
| h3 then h4 | 27.hxg5 | [e4g5](e4g5.dag.xz) |
| h4 then h5 | 27.hxg6 | [e4g6](e4g6.dag.xz) |

Each capture resets the halfmove clock. The two new stream names give the surviving White pawn squares. Their [replay results](replay.csv) are measured from the endgame boundary.

| Pawns | Distinct states | Black choices | Maximum plies | Maximum quiet run |
|---|---:|---:|---:|---:|
| e4, g5 | 14,667,876 | 9,323,649 | 182 | 99 |
| e4, g6 | 6,566,517 | 4,148,003 | 194 | 99 |

Counts are per stream. The same state may appear in multiple proofs. Only Black choices are stored. Replay regenerates all legal White moves, tests for cycles and checks the quiet clock. Neither reaching a search limit nor revisiting a state is accepted as a draw.

## What worked

Both table-guided root traversals stopped at the 19.1 million state limit during a knight-promotion continuation. We retained the positions they reached and split the work at promotion. For the e4, g6 position the relevant line was 27...Bf1 28.g7 b5 29.g8. For e4, g5 it was 27...Nb8 28.g6 Ba4 29.g7 b5 30.g8. These describe discovery paths. Graph reduction can choose other moves.

We ran native DFPN for the smaller promotion cases. For the harder cases we traversed the public tables with a higher limit of 36 million states per job. The e4, g5 knight job completed at 19,645,417 states. Its earlier incomplete input left the root unresolved. Adding the completed traversal allowed the graph reducer to reach that root from Black terminal wins.

The [reducer](../promotions/kings/reduce.cpp) reconstructs legal edges between positions even when those edges were absent from the original traversals. An incomplete candidate can supply states, but every White reply must lead to a proven win before its parent can be certified. The exported strategy is checked again independently of the tables.

The [measurements](reduction.csv) cover the two successful reduction runs on GB10 CPU cores. They exclude discovery, compilation, compression and verification. They cannot establish a CPU versus GPU advantage.

## Repeat the search

The two TSV files list each starting board followed by the five promotion jobs. The corresponding SHA-256 files identify the input streams for reduction. The much larger raw searches are omitted. The compressed [cache manifest](cache.sha256.gz) records the final local table inventory, including unused files. The [generation notes](../promotions/kings/) identify the public archives.

With a local cache, Cargo and Rust 1.95+, try the following from this directory.

```sh
TABLES=/path/to/tables bash regenerate.sh e4g5
TABLES=/path/to/tables bash regenerate.sh e4g6
```

This optional experiment uses table guidance for every child and a fixed cache. In the original search we loaded missing tables on demand and used DFPN for some children. The script can take different paths or fail to close a root. It leaves the candidates in a fresh temporary directory. The offline command above checks the exact published results.
