# Two moves survive the rook exchange

This continues the [11...b5 line](../) after
1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2 6.Bb2 Rxb2
7.e3 Rxd2 8.Kxd2 c5 9.Kc3 Qc7 10.Na3 Qxh2 11.Rxh2 b5 **12.Nxb5 h6
13.Rxh6 Rxh6**. The [earlier work](../../safety/) verifies the two
other Black recaptures lose. White to move has 22 legal choices here.

```text
2b1kbn1/3pppp1/7r/1Np5/2P5/2K1P3/5PP1/5BN1 w - - 0 14
```

Twenty moves lose to Black. **14.Kb4** and **14.Nd6** are open.
After 14.Kb4 Black must play 14...cxb4. After 14.Nd6 Black can
recapture with the rook or pawn. The rook recapture allows the
verified White win 15.Kb4, so a Black win needs 14...exd6.

| After | Black wins checked | Open White choices |
| --- | ---: | --- |
| 14.Kb4 cxb4 | 14/17 | 15.f3, Nd6, c5 |
| 14.Nd6 exd6 | 11/17 | 15.Kb4, Kb3, Kb2, Kc2, Kd2, f3 |
| 14.Kb4 cxb4 15.Nd6 exd6 | 7/11 | 16.Nh3, Ne2, f3, e4 |
| 14.Nd6 exd6 15.Kb4 cxb4 | 7/11 | 16.Nh3, Ne2, f3, e4 |
| 14.Kb4 cxb4 15.f3 d6 16.Nxd6 exd6 | 7/9 | 17.g4, e4 |

The two 16th-move rows lead to the same position. The script replays
the strategies under each history. A win for Black there would cover
two gaps. Conversely, in the first order Black could also respond to
15.Nd6 with 15...Rxd6. In the second order 15...cxb4 is forced.

After 15.f3 the choice of 15...d6 is a trial. If Black chooses it,
16.Nxd6 is forced. Black has two captures, and **16...Rxd6 17.Bd3**
wins for White. After 16...exd6, the largest checked defense in
this cut answers **17.Be2** with **17...Ba6**. It uses 5,341,273
states. Neither the unresolved branches nor 11...b5 have a verdict here.

## Replay

Use the Linux [week binaries](../../../../../build.sh), Bash and zstd.
Run the following from the repository root.

```sh
d=bench/deterministic/week/alternatives/bc6/joint/retreat/b5
bash "$d/replay.sh" "$WEEK_BIN" new-b5
```

The script regenerates the legal moves, compares the full set of
announced histories and checks the signs. Both the mailbox and
bitboard engines replay 53 trees (5,743 nodes) and 15 strategy DAGs
(24,699,071 states including repeated histories). The two negative
signs in [checked.tsv](checked.tsv) are White wins at Black-to-move
positions. Positive signs here are Black wins. The first three columns
are history, side-to-move result and unfolded tree size. DAG rows also
give states, strategy moves and height. The archived trees and move
streams suffice without tables, GPU or downloaded proofs.

## How the strategies were found

[GPU measurements](gpu.tsv) cover discovery batches. Several include
positions outside the final cut. The b5g and brp batches screen the
first two decisions. The h6ct batch screens the shared 16th move, and
drg1 screens both recaptures on d6 after 15.f3 d6. Results from scout
or search alone never assign a verdict.

[Selected CPU requests](request.tsv) give the history, table cutoff,
DFPN slots, completion budget, profile and scale. They include
alternative tries. The [pilot](../../../../../recovery/strike/ten-g3/pilot/)
targeted Black with positive sign and pruning level 6. Small branches
were combined at their exact parents. For example, 15.f4 was split at

```text
15...d5 16.cxd5 g5 17.fxg5 Ba6 18.gxh6 Bxb5 19.Bxb5 Nxh6
20.Bxe8 b3 21.Bxf7 Nxf7
```

All seven White replies were covered. The independent checks start
before the split. For 17.Be2 the first completion at reset depth 14
left one decision pending in 5,341,235 states. Resuming that stream
with reset depth 48 and a 5,200,000 step budget settled the remaining
choice in 6,369 calls. The initial stage and the resume are discovery
costs only. Replay always starts from the actual opening history.
