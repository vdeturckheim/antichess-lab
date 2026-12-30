# Two replies to 5.g4 lose in the 2.Qa4 line

The [root](root) is **1.c4 Nc6 2.Qa4 d5 3.Qxc6 bxc6 4.cxd5 Qxd5 5.g4**. Black has four legal captures. Two remain unresolved, so the position is open.

| Black capture | Checked result from this archive |
| --- | --- |
| 5...Qxd2 | White wins with **6.Bxd2** in a 47-node proof |
| 5...Qxh1 | White wins with **6.h4** in a 968-node proof |
| 5...Bxg4 | Black wins after [14 of 19 White moves](../qa4-king/) |
| 5...Qxa2 | White must play 6.Rxa2. Then 6...Bxg4 7.Rxa7 is forced and Black still has two choices |

## Which continuation to try

After **5...Bxg4** the [original six gaps](bishopfirst.open) are down to **6.a3, 6.a4, 6.Na3, 6.Nc3 and 6.b3**. The [10...f5 proof](../qa4-king/) closes 6.Kd1 in both move orders. The earlier 10...Kd7 strategy below had a single outstanding continuation. Both 82.6 million slots at profile 13, scale 10 and 67.4 million slots at profile 14, scale 0 left the same [position](king.open).

```text
5...Bxg4 6.Kd1 Bxe2 7.Nxe2 Qxa2 8.Rxa2 Rc8 9.Rxa7 Ra8 10.Rxc7 Kd7 11.Rxc6
```

After **5...Qxa2 6.Rxa2 Bxg4 7.Rxa7**, try both of the following.

* **7...Rxa7** has Black wins after 8 of 17 legal White moves. The CPU search left 74 unanswered histories. A CUDA pass plus checked recombination reduced this to [40](rook.open) across the same nine eighth moves.
* **7...Bxe2** gives White five legal captures. For **8.Rxa8**, this choice of Black strategy has [one gap](bishop.open) after **8...Bxf1 9.Rxe8 Bh3 10.Rxf8 h5 11.Rxg8 Rxg8 12.Nxh3 Ra8 13.Ng1**. The other four eighth moves remain open. One gap here only describes the strategy after 8.Rxa8.

Each gap is a full UCI history. A different choice by Black can change the frontier. Counts do not estimate remaining search time.

## Reproduction

The archive contains 192 independently replayed trees including overlapping subtrees. [signs.tsv](signs.tsv) gives each full history, the side-to-move result and the number of nodes. The two White refutations are losses for Black to move after 6.Bxd2 and 6.h4. All unresolved histories remain unsigned.

Run on Linux with zstd from the repository root. Replay uses the native mailbox and bitboard checkers and a fresh private book. It checks the move counts and reconstructs the three incomplete strategies with search disabled.

```bash
week=bench/deterministic/week
d=$week/recovery/qa4-c6
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin"
```

To repeat the CPU search, use `bash "$d/run.sh" "$t/bin" "$t/search"`. Passing the path to an existing resident GPU service directory as a third argument additionally repeats the four GPU batches. For a short CPU smoke test use the following command.

```bash
ONLY_KEY="$(cat "$d/root")d5d2c1d2" bash "$d/run.sh" "$t/bin" "$t/smoke"
```

[CPU settings](cpu.jobs) list the history, target color, slot budget, profile, scale and split depth. [CPU records](cpu.csv) give the history, expansions, slots used, extracted subtrees, unresolved continuations and elapsed seconds. The 42 searches recorded 581,870,383 expansions in 121.02 summed seconds, with up to two running together. The four resident passes used the histories in the corresponding keys files.

| CUDA log | Scope |
| --- | --- |
| [First](gpu.tsv) | 74 positions under 7...Rxa7 and four under 7...Bxe2 |
| [Second](gpu2.tsv) | Additional 7...Rxa7 and 8.Rxa8 continuations |
| [Third](gpu3.tsv) | All 39 sixth moves after 5...Bxg4 and 5...Qxh1 |
| [Fourth](gpu4.tsv) | Selected continuations of the two remaining candidates |

The GPU batches recorded 21,316,431 expansions and 2,814.88 milliseconds of service time. The CPU and GPU had different workloads. These totals cannot establish a speedup.

## Continue the six open replies to 5...Bxg4

Two workers import the 192 checked witnesses into private books and split the six keys evenly. Set `rank` to 2 or 3, `owner` to the resident GPU service path and `end` to a Unix deadline in seconds. The other two workers explore 5...Qxa2 from [7.Rxa7](../qa4-pivot/).

```bash
bash "$d/seed.sh" "$t/bin" "$t/queen2" "$rank"
ROTATE_EPOCH=queen2 SHARED_BOOK=1 TRACK_FILE="$t/queen2/tracks" \
  SLICE_SECONDS=23 STEPS=11 RECOVER=1 MIN_FREE_KB=178000000 MIN_RAM_KB=48500000 \
  bash "$week/alternatives/supervise.sh" "$t/bin" "$owner" "$t/queen2" "$rank" "$end"
```

## Combining partially explored strategies

Use [snapshot.sh](snapshot.sh) with the week binaries, the directory holding the two Black DAG verifiers, one active lane directory and a fresh output directory. Further arguments may list full tree TSVs. It reads completed Black rounds and asks the local book for verified continuations. For a live measurement the book may gain results between reads. Each output is a snapshot. The four `snapshot*.tsv` files record one run with the [192 earlier trees](proofs.zst) supplied as an extra input.

Fields are opening history, unique graph keys, tree rows, and numbers of unresolved positions using the default traversal, cost ordering, and cost ordering with White refutations excluded. The last option can reopen decisions above a known loss. None of these counts certifies a position. Even a fully assembled stream must pass both long-history verifiers.

A [replayable comparison](compare/) explains why the qualifier matters. Once the [four 6.Nc3 wins](../qa4-nc3/) were included, cost ordering alone reported three gaps. Two paths passed through known White wins. Accounting for those refutations produced a different partial strategy with 27 gaps and neither conflict. Reproduce this with `bash "$d/compare/replay.sh" "$t/bin" "$t/compare"`.

The same snapshot also provides [14 more White wins](early.tsv) from the 6.Kd1 line. The shortest prefix rules out 6...Qxh1. Three more eliminate 8...c5, 8...e5 and 8...e6 after 6...Bxe2 7.Nxe2 Qxa2 8.Rxa2. Ten are replies to Black moves after 8...Rc8 9.Rxa7. Both checkers verify all 6,268 nodes.
