# The promotion choice after 1.c4 Nc6 2.Qa4

**2.Qa4 remains unresolved.** We found and replayed a White win against one choice on Black's tenth move. The same queen promotion loses if Black offers the rook on the next square.

## Why the rook's destination matters

Follow this antichess line, in which both kings are ordinary capturable pieces.

```
1.c4 Nc6 2.Qa4 b5 3.Qxb5 Nb4 4.Qxd7 Bxd7
5.Na3 Nxa2 6.Rxa2 Bb5 7.cxb5 Qxd2 8.Kxd2 c6
9.bxc6 Kd7 10.cxd7
```

After **10...Re8**, White wins with **11.dxe8=Q**. The [21,247-node certificate](queen.tsv.gz) includes every legal Black response, including two move orders that reached the same position after 14.Nh3. Promoting to a rook, knight or bishop instead loses. We have no verdict on the king promotion here.

After **10...Rc8**, both **11.dxc8=Q** and **11.dxc8=R** lose. The following table shows the verified White wins among the 12 legal Black responses to each remaining promotion. These counts describe search coverage. They cannot determine the promotion's outcome while even one Black reply remains open.

| White move | Black replies with a verified White win | Replies still open |
|---|---:|---|
| 11.dxc8=B | 9 | a6, f5, f6 |
| 11.dxc8=K | 9 | f5, g5, h6 |
| 11.dxc8=N | 6 | e5, e6, f5, g5, g6, h6 |

The [promotion proofs](promotions.tsv.gz) cover these results. The two [other White choices](bridge.tsv.gz) on the way to the promotion, 7.Nxb5 and 8.Bxd2, both lose. The checker reconstructs the line from 5.Na3 to the three open promotions and requires a certificate for every omitted White move.

## Six open histories in the primary strategy

In the line through 4...Bxd7, **16 of 19** legal fifth moves lose. The remaining choices are 5.Na3, 5.g4 and 5.Nc3. Our strategy stops at the first two and follows the third.

```
5.Nc3 Nxa2 6.Nxa2 Nh6 7.c5 Bh3 8.gxh3 Qxd2 9.Kxd2
9...Ng4 10.hxg4 f5 11.gxf5 g6 12.fxg6 hxg6
```

The other open seventh move is 7.Rb1. In the position after 12...hxg6, **19 of 22** White replies lose. These three histories remain open.

- 13.Kc2 Rxh2 14.Rxh2 Bh6 15.Bxh6
- 13.Kc3 Rxh2 14.Rxh2 Bh6 15.Bxh6
- 13.Nf3 Rxh2 14.Nxh2 Rd8 15.Kd1

The [six histories](open.txt) and [81 Black wins](black.tsv.gz) account for all White choices in this partial strategy. Its open positions have very different search costs.

A second path from 4.Qxd7 reaches the same board with Black to move.

```
4...Qxd7 5.Nc3 Nxa2 6.Nxa2 Qxd2 7.Kxd2 Bh3 8.gxh3 Nh6 9.c5
```

The checker compares the [two positions](joins.txt) and replays 42 Black wins and [13 White counterexamples](white.tsv.gz) from each actual history. The counterexamples exclude several candidate Black decisions, including 9...a5, 9...e5, 9...e6 and 9...f5. Every replay checks legal captures, move history, repetitions and quiet clocks.

## Reproduce

Use Bash, gzip, awk and a C++23 compiler on Linux. From the repository root run

```sh
bash bench/deterministic/week/alternatives/qa4/verify.sh
bash bench/deterministic/week/alternatives/qa4/rerun.sh /tmp/qa4-rerun
```

The first command checks all stored proofs with two independent parsers and move generators. The second requires a new output directory. It replays the inherited opening coverage, then repeats [102 native DFPN searches](attempts.csv) without the position cache. It independently checks the resulting outcomes against 85 targets covering the shared line, refutations and promotions. The selected jobs recorded 254,499,374 expansions. The times are per-job elapsed seconds under concurrent load and exclude other exploratory searches, composition and replay.
