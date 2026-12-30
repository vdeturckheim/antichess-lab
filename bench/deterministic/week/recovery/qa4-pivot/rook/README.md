# Black wins after 1.c4 Nc6 2.Qa4 d5 3.Qxa7

**3...Rxa7 wins.** Black also wins after 3.cxd5 Qxd5 4.Qxa7. That closes the rook arm of the [two-board strategy](../). Only **one distinct position** is left in this strategy. Neither 2.Qa4 nor 1.c4 has been decided.

| Proven root | First Black choice | States | Black choices | Longest continuation |
|---|---|---:|---:|---:|
| [3.Qxa7](parents.tsv) | 3...Rxa7 | 144,966 | 68,733 | 110 plies |
| [3.cxd5 Qxd5 4.Qxa7](parents.tsv) | 4...Rxa7 | 144,964 | 68,732 | 108 plies |
| [5.d4](roots.tsv) in either order | 5...Qxa2 | 116,021 | 56,319 | 106 plies |

## The remaining position

After **3.Qxc6 bxc6 4.cxd5 Qxd5 5.g4** or **3.cxd5 Qxd5 4.Qxc6 bxc6 5.g4**, Black has the move.

```text
r1b1kbnr/p1p1pppp/2p5/3q4/6P1/8/PP1PPP1P/RNB1KBNR b - g3 0 5
```

[Two of Black's four captures lose](../../qa4-c6/). Either remaining capture could settle this defense if it wins. A failure on this line would still leave other ways of playing 2.Qa4. Equal FENs justify sharing the search. Each proof must replay with its own history.

## What closed the rook arm

A [worker checkpoint](history) left 6,306 deferred histories on the first round and one on the second. Rebuilding that round supplied a graph of 35,402 records and 6,517 [book or terminal replies](hits.zst). Both tree checkers confirmed these replies. The single missing position was Black to play after 20.Ke2. The only capture there is 20...fxe2.

A [five-piece pilot](request.tsv) expanded 329 nodes. It proposed a [short plan](plan.zst) with 215 states. The [completed strategy](gap.tsv) has 115,244 distinct states. Replay checks it all the way to terminal positions. The pilot, completion and both checks took [1.44 seconds](seconds) on the shared worker. This excludes generating the partial strategy, table installation, assembling parents and checking the earlier roots.

How the solver merges the parts matters. Traversing the same graph in the default order still produced [23 gaps](default.tsv). With `JOIN_SELECT=1` the joiner propagates costs up from leaves, selecting one Black move and accounting for every White move. That found a strategy with zero gaps. Independent verification then accepted both 5.d4 histories. Joining the remaining verified fifth moves produced the two earlier roots above. The strategy at 3.Qxa7 would have 97,904,029,463 nodes if expanded as a tree.

## Reproduce from the repository root

Use Linux with the [week dependencies](../../../), Bash, GNU tools and Zstandard. The following uses no GPU or table files. The first two lines of the replay describe the earlier seed data. The final output gives the two earlier certificates and the residual count.

```bash
week=bench/deterministic/week
d=$week/recovery/qa4-pivot/rook
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
mkdir "$t/black"
g++ -std=c++23 -O3 -march=native -I. -Ibench/hard-search "$week/bridge/verify.cpp" -o "$t/black/verify"
g++ -std=c++23 -O3 -march=native -I. -Ibench/hard-search "$week/bridge/verifybits.cpp" -o "$t/black/verifybits"
bash "$d/replay.sh" "$t/bin" "$t/black" "$t/result"
```

The resulting `arms/1.dag` and `arms/2.dag` contain the two earlier proofs. The script also compares the regenerated 5.d4 stream against the [saved stream](d4.zst) and checks the exact two outstanding keys in `open`.

The optional fourth argument is an uncompressed candidate Black DAG for 5.g4. The script replays it on both residual histories before attempting to assemble a 2.Qa4 proof. The final output must pass both checkers from 2.Qa4. An intentionally misplaced 5.d4 proof failed the 5.g4 replay. The successful final assembly path awaits a 5.g4 proof.
