# How much does the weakest Black reply change the assessment?

**There is a stronger case for White after 1...Nc6 than for White after 1.c4 overall.** Among the seven unconfirmed or tentative defenses where White can choose the second move, both search settings identify **1...c6** as the hardest for White at 96 million slots. The eighth defense, **1...b5**, forces a capture. Its score changes substantially when we restart one move later. We still have no complete refutation and no basis for numerical odds.

## The four additional defenses

These are the four missing rows from the [previous comparison](../), using the same native search and the same budget per trial. Higher scores favor investigating White. The two target colors and two profiles all selected the same White move on each row. This measures sensitivity to search settings within one solver. [The calibration controls](../responses/) include both a known loss scoring above zero and a known win below zero.

| After 1.c4 | Legal choices | Flat | Weighted | White move |
|---|---:|---:|---:|---|
| e6 | 22 | 2.699 | 3.045 | 2.c5 |
| a6 | 22 | 2.764 | 3.066 | 2.a4 |
| g5 | 22 | 2.785 | 3.097 | 2.f4 |
| b5 | 1 | 0.439 | 0.428 | 2.cxb5 |

The earlier **1...c6** scores were 1.798 and 1.773. The public label for **1...g5** was tentative in the [source survey](../../../#labels-and-measurement). [Four first replies](../../../../../../c4root/) have complete White strategies checked locally. The other public labels are useful comparisons, with no effect on that count.

## What the forced capture hides

We restarted at every Black second move after **1.c4 b5 2.cxb5**. For a positive control we repeated the experiment after **1.e3 b5 2.Bxb5**, a forced capture in [Watkins' White win](https://magma.maths.usyd.edu.au/~watkins/LOSING_CHESS/LCsolved.pdf). Each has twenty legal replies, and the later choices differ substantially. At 6.4 million slots per trial, **four** White wins after 2.cxb5 and **seven** after 2.Bxb5 passed independent replay. Thirteen of the twenty replies therefore resisted even in the known win.

The [four local wins](shortest.tsv) are against **2...Bb7, 2...d5, 2...e5 and 2...f5**. Those rows cover Black second moves. None adds a first move to the opening count. Other branches have no verdict from this experiment. On **2...a5** and **2...c5** the only move is the en passant capture. Both histories are evaluated from the opening.

We increased the budget to 96 million on four branches. Two were existing targets, **2...d6** and **2...e6**. The weaker White estimates in the smaller trial selected **2...g6** among unresolved 22-choice positions and **2...Ba6** among single-choice positions. This was an adaptive follow-up.

| After 2.cxb5 | Flat | Weighted | Leading move in all four trials |
|---|---:|---:|---|
| d6 | 4.082 | 4.132 | 3.g4 |
| e6 | 4.405 | 4.782 | 3.b4 |
| g6 | 4.323 | 4.535 | 3.a4 |
| Ba6 | 2.857 | 3.043 | 3.bxa6 forced |

The **3.g4** preference survives the budget increase. The [4.Qc2 follow-up](queen/) checks 37 White wins across 69 continuations at the fifth move. The next forced capture is **3...Bxg4**. At move four the flat search prefers Qc2 and the weighted search prefers b6. This is a concrete alternative to keep alive in the [Black campaign against 1.c4](../../../../#what-would-count-as-a-solution). On **2...g6**, three of the four smaller searches selected 3.b6. All four deeper searches preferred 3.a4. We cannot combine the largest continuation scores to estimate the root. Black chooses the reply and each restart discards work done on the parent.

## Reproduce

The 192 trials across four Linux GB10 machines expanded 3,865,314,576 nodes in total. The timed processes used 1,166.84 user CPU seconds. The largest process reached 2,055,680 KiB RSS. [Times](times) report rank, phase, target, wall seconds, user seconds and peak KiB. [Raw rows](raw.tsv) use the [earlier column definitions](../../../#labels-and-measurement). [Paths](paths.tsv) record selector choices. The [first tables](scores.tsv) and [four deeper continuations](follow.tsv) report the two target colors averaged as log₂(DN/PN) for each profile. W means an independently verified win, and NA excludes invalid estimates.

The [audit](audit.sh) checks the two forced captures, all forty continuations, all 192 selector paths, phase budgets, profile coverage, and all 28 [proof streams](proofs.zst) including repeats. Each stream goes through separate array and bitboard verifiers. The [shortest list](shortest.tsv) reports history, outcome for the side to move and node count for the smallest verified tree of each position. Linux with C++23, zstd, Bash 5, SQLite headers and GNU tools suffices. No endgame downloads or GPU required.

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/remaining
t=$(mktemp -d)
bash "$week/build.sh" "$t/tools"
bash "$d/audit.sh" "$t/tools" "$t/check"
```

For fresh searches run one rank per machine. Collect the directories under the same names in one shared path. The last command checks all deterministic columns, selector traces and results against the archive.

```bash
rank=0
nice -n17 bash "$d/trial.sh" "$t/tools" "$rank" "$t/$rank"
nice -n17 bash "$d/second.sh" "$t/tools" "$rank" "$t/$rank" "$t/s$rank"
# After collecting 0 through 3 and s0 through s3
bash "$d/audit.sh" "$t/tools" "$t/repeated" "$t"
```

The first collection attempted a single replay containing duplicate roots. The checker rejected the batch. We kept the original trial files and ran [one replay per output](finish.sh) followed by a consistency check across all duplicate roots. Independent archive replay passed on another worker.
