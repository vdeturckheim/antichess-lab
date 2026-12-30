# Where the Qb3 and Ke3 strategies converge

The two [plans](../qb3/) against 9...g5 both run into 10...Nd5 and 10...Ne6. After 10...Nd5 11.Qxd5, the only board difference is the White king on d2 or e3. This is an unusually close match for testing proof reuse. The king can be captured, can be offered as a sacrifice, and can block a compulsory capture. Moving it can invalidate a proof.

## Reuse test

[Donors](donors.zst) are 409 independently replayable subtrees from the two searches. They cover 16 and 9 direct replies respectively plus deeper subtrees. At the direct roots [strategy repair](borrow.cpp) transferred zero of the 25 replies. Projecting every donor and descending up to four additional plies produced 14 verified fragments. In both cases the repair procedure can follow the original strategy on a changed board, including substituting a forced move when the proposed move is absent.

An [exact index](meet.cpp) built from all nonterminal donor boards found 127 reusable subtrees within six plies of the listed targets. The index compares all 66 bytes including the side and en passant field. When multiple proofs reach a board, it retains the shortest serialized one. Every lookup replays the proof under the destination's whole history. Both independent checkers then replay the results.

| Source to destination | Indexed boards | Listed start histories | Exact matches passing both checks | Search seconds |
|---|---:|---:|---:|---:|
| Qb3 to Ke3 | 106,575 | 9 | 63 | 0.66 |
| Ke3 to Qb3 | 104,854 | 3 | 64 | 0.21 |

The searches visited 1,743,308 histories. They stop the current branch on an accepted proof. No start hit its 900,000 visit cap. Some starts are nested, including 12...a5 under the Qb3 rook line. The 127 hits count separate histories and can share a board. None by itself closed a missing 11th reply. The timings cover indexing and search on a shared GB10 CPU. The repair search has different targets and bounds, so the counts cannot establish a speedup. The [new direct wins](replies/) came from fresh search and combining certificates. A separate [graph proof](f6/) for 11...f6 raised the Ke3 line to **12 of 18**. Its [replay](f6/#offline-replay) uses the White graph checkers.

For example, after **10.Ke3 Nd5 11.Qxd5** all three lines reach the same board with White to play. Each can reuse a verified 15,551-node proof from the other strategy.

* 11...Nf6 12.Qxf7 Kxf7 13.Kd3 g4 14.Kd2 Ng8
* 11...f6 12.Qxg5 fxg5 13.Kd3 g4 14.Kd2 Kf7
* 11...Rd8 12.Qxf7 Kxf7 13.Kd3 g4 14.Kd2 Ra8

## Reproduction

From the checkout root on Linux, with the dependencies of the [previous screen](../qb3/), run

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/c6/share
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/build.sh" "$t/tools"
bash "$d/test.sh" "$t/tools" "$t/bin" "$t/test"
bash "$d/replies/replay.sh" "$t/bin" "$t/replayed"
bash "$d/replies/search.sh" "$t/bin" "$t/fresh"
```

The [exact log](meet.tsv) gives each destination, index size, visited histories, hits and accepted hits. The [repair log](transfer.tsv) gives attempts, unchanged proofs, repairs, illegal history skips and emitted proofs in that order. Its first two rows use direct donors. Its next two use all donors. Each pair starts with Qb3 as source. The [checked rows](verified.tsv) give the destination, result for the side to move and tree size. The [timings](measured.tsv) give stage, wall seconds and peak RSS in KiB. Stage 0 uses Qb3 as source. Stage 1 uses Ke3.
