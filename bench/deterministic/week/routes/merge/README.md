# Recovering a shorter list of positions to prove

**Black wins after 1.c4 b5 2.cxb5 d6 3.Qc2 Bb7 4.Qxh7 Rxh7 5.e4.** Two independent verifiers checked the [complete strategy](rank3/parent) at 1,159,594 distinct states. It has 674,658 Black choices and a maximum remaining length of 164 plies. Unfolding it literally would visit 74,359,591,976,797,102 nodes.

This leaves **5.f3 and 5.Nf3** as the only unresolved White choices out of 20 after 4...Rxh7. The other fourth move, 4.Qxc7, has a checked Black win. Four specific wins would establish that 3.Qc2 loses. A failed continuation still leaves Black free to change strategy. The opening remains unresolved.

```text
After 4...Rxh7                 After 5.e4 Bxe4
8 r n . q k b n .              8 r n . q k b n .
7 p b p . p p p r              7 p . p . p p p r
6 . . . p . . . .              6 . . . p . . . .
5 . P . . . . . .              5 . P . . . . . .
4 . . . . . . . .              4 . . . . b . . .
3 . . . . . . . .              3 . . . . . . . .
2 P P . P P P P P              2 P P . P . P P P
1 R N B . K B N R              1 R N B . K B N R
  a b c d e f g h                a b c d e f g h
```

| Proposed line after 4...Rxh7 | Remaining Black wins needed |
|---|---|
| 5.f3 Rxh2 6.Rxh2 Bxf3 | 7.Nxf3 and 7.exf3 |
| 5.Nf3 Rxh2 6.Rxh2 Bxf3 | 7.exf3 and 7.gxf3 |

Although 7.exf3 occurs twice, the knight on g1 survives in only the first line. Replaying a strategy at the wrong board cannot establish either result.

## The scheduling change

The [first CPU run](../../final/a3/siblings/) left twelve positions in one plan for 3.Qc2. Four CPU and CUDA repair rounds then ended with 69, 51, 40 and 49 unresolved histories. We retained every graph. Later searches often changed the proposed moves, but their subproofs can still help an earlier strategy.

1. [Compile](merge.cpp) all candidate moves in the saved graphs. Verify every library lookup against the full game history. On the opponent's turn regenerate all legal replies. Count one unresolved position for an open choice with no usable continuation. Treat a draw-risk prefix as unusable.
2. At each of our decision points, prefer an explored move needing fewer unresolved histories, breaking ties by size. This optimization considers only supplied edges. An unresolved leaf and its descendants can have radically different costs.
3. Save the complete subtrees from this strategy, independently replay them, then add them to a separate library. Compile each earlier checkpoint again. In particular a complete 4.Qxc7 subtree and a 7.gxf3 subtree answered two positions from the earliest plan.

| Black target | Unresolved histories in the last search | First graph using final library | First graph after adding composed proofs | Fewest across the five recompiled graphs |
|---|---:|---:|---:|---:|
| [3.f4](rank0/measurements.tsv) | 8,756 | 1,625 | 1,567 | 1,567 |
| [3.g4](rank1/measurements.tsv) | 651 | 809 | 772 | 719 |
| [3.Qa4](rank2/measurements.tsv) | 1,982 | 55 | 55 | 55 |
| [3.Qc2](rank3/measurements.tsv) | 49 | 8 | 6 | 6 |

The first column counts gaps reported by the search scheduler. The compiler explicitly expands missing opposing responses to give positions with the proposed winner to move. That can increase the count, as on 3.g4. None of these ratios measures time saved. On 3.Qc2 the shorter list gave us two tractable positions in the 5.e4 branch.

## Closing 5.e4

The six-history strategy uses [129 checked subtrees](rank3/signed) containing 473,834 nodes. Of those, 109 cover deviations in the 5.e4 line. We finished the two remaining positions there separately, then checked the entire 5.e4 strategy after joining.

| Continuation after 5.e4 Bxe4 | States | Search seconds | Completion seconds |
|---|---:|---:|---:|
| [6.Nf3 Bxf3 7.gxf3 Rxh2 8.Rxh2 Nc6 9.bxc6 e6 10.Rh6 Nxh6 11.f4](rank0/leaf-stats) | 21,058 | 9.52 | 0.04 |
| [6.f3 Rxh2 7.Rxh2 Bxb1 8.Rxb1 Nc6 9.bxc6 e6 10.Rh4 Qxh4 11.d4](rank2/leaf-stats) | 937,498 | 14.13 | 13.83 |

Both positions used [native pilot search](../../recovery/strike/ten-g3/pilot/) with a four-piece exit, six-piece pruning, 164M slot limit, profile 13 and scale 4. We used a 135M-step completion limit with reset depth 14. These times exclude earlier searches, table preparation and verification. Each row in [leaves](rank3/leaves) gives the full history, mover sign, unfolded visits, distinct states, stored choices and height. Leaf statistics give the history, the two pilot diagnostics, and timing for proposal, completion, array verification and bitboard verification in that order.

## Replay from the public archive

On Linux, from the repository root, install the [week dependencies](../../) and use Bash, GNU time and zstd. The checks require no opening database, GPU or endgame tables.

```bash
p=bench/deterministic/week
d=$p/routes/merge
t=$(mktemp -d)
CERT_NODES=2000000 bash "$p/build.sh" "$t/tools"
bash "$d/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/tools" "$t/bin" "$t/check"
```

[Replay](replay.sh) reconstructs the exact missing siblings, checks both proof representations, tests an illegal edge and a removed certificate, and verifies that a premature 3.Qc2 join returns exactly the four outstanding histories. [Worker 0](rank0/replay.time), [1](rank1/replay.time), [2](rank2/replay.time) and [3](rank3/replay.time) took 15.10–24.07 seconds with the tools already built, including compiling the compact choice decoder. The public archive stores only the moves needed for verification.

## Repeat discovery on the cluster

Run the [sibling search](../../final/a3/siblings/) and its four-round extension with each worker's own `rank`. Use the completed offline directories from the same worker. Then run

```bash
bash "$d/compile.sh" "$t/tools" "$t/bin" "$rank" "$t/direct" "$t/extra" "$t/merged"
```

The script refuses a nonempty write-ahead log or rollback journal. It works on disposable copies and requires the source to stay closed. The GPU and machine load can change which trials run before a deadline. Successful regeneration of the stored strategy is independently testable with the replay command.

Each rank records the following data.

* `search.tsv` contains the initial report followed by four further reports in the [repair format](../../final/a3/). `retries.tsv` prefixes each CPU trace row by round. `gpu.tsv` does the same for [scout records](../../gpu/). The file `time` covers the four additional rounds and excludes the pre-existing server.
* `measurements.tsv` gives rank, compilation pass, root, visited histories, library hits, unsafe prefixes, unresolved histories, distinct unresolved boards, exported trees and exported nodes. The final four values are elapsed seconds, user seconds, peak KiB and exit status for compilation alone. The separate replays follow compilation. Pass zero uses the first graph. Passes before and after share that graph and differ in the library available.
* Counts may overlap between graphs. The four workers searched different positions. No numerical probability of a win or a sub-week proof follows from this experiment.
