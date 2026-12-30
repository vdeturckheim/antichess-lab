# Only 11...b5 and 11...d5 remain for a Black win

This cut starts from the [open knight line](../kc3/README.md)
after 1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5 9.Kc3 Qc7 **10.Na3**. The next
moves, **10...Qxh2 11.Rxh2**, are forced.

Of Black's 15 legal moves here, 13 allow verified White wins. The
two remaining moves are 11...b5 and 11...d5. The [b5 work](../safety/)
explores the first. This experiment tests the second. Neither move
has a verdict here.

## One position would suffice

After **11...d5** White must capture either the h-pawn or the d-pawn.
A Black proof at the following board would settle both lines.

```text
12.Rxh7 Rxh7 13.cxd5 c4 14.Kxc4
12.cxd5 c4 13.Rxh7 Rxh7 14.Kxc4

2b1kbn1/1p2pppr/8/3P4/2K5/N3P3/5PP1/5BN1 b - - 0 14
```

In the first line 13.cxd5 is compulsory. In the second line
White can instead play 13.Bxc4, 13.Nxc4 or 13.Kxc4. All three
lose. After 13.Rxh7 only 13...Rxh7 is legal. On move 14 both
orders have precisely three captures. The bishop and knight
captures lose, leaving 14.Kxc4.

This is a sufficient strategy for Black if completed. Refuting the
shared board alone would leave alternative Black plans. After
12.Rxh7, 12...dxc4 loses. After 12.Rxh7 Rxh7 13.cxd5 White has
checked wins against 21/25 replies, leaving 13...c4, b5, Rh3 and
Bh3. After 12.cxd5 White has checked wins against 17/20, leaving
12...c4, b5 and Bh3.

## The common position

At **14.Kxc4**, 19 of 24 replies lose to White. The five open
replies are 14...b5, Be6, Kd7, Rh3 and Bh3. Two of them transpose
again.

```text
14...Rh3 15.Nxh3 Bxh3 16.gxh3
14...Bh3 15.Nxh3 Rxh3 16.gxh3
```

In either order 15.gxh3 loses, and after 15.Nxh3 both subsequent
captures are forced. This gives four histories reaching the same
board. The tests check all four from 1.c4.

| Position | Winner covered | Coverage | Remaining moves |
| --- | --- | --- | --- |
| 16.gxh3 | White | 3/12 | b6, b5, f6, f5, g6, g5, Kd8, Kd7, Nh6 |
| 16...Kd8 | Black | 15/18 | 17.Nb1, Nc2, d6 |
| 17.d6 exd6 | Black | 9/18 | 18.Be2, Bd3, f3, f4, e4, h4, Kc5, Kb5, Kb4 |
| 17.Nb1 Nh6 | Black | 16/18 | 18.h4, d6 |
| 17.Nc2 Nh6 | Black | 18/20 | 18.h4, d6 |
| 17.Nb1 Nh6 18.d6 exd6 | Black | 14/18 | 19.Na3, Kc5, Kb4, Kd3 |
| 17.Nc2 Nh6 18.d6 exd6 | Black | 16/20 | 19.Na3, Kc5, Kb4, Kd3 |

The last two rows have one more shared position
after 19.Na3. The holes are specific to this evidence. No timeout
is treated as a draw or proof.

## Independent replay

From the repository root on Linux with Bash, zstd and the [week
binaries](../../../../build.sh), run

```sh
d=bench/deterministic/week/alternatives/bc6/joint/retreat
bash "$d/replay.sh" "$WEEK_BIN" new-retreat
```

The script checks every legal denominator and the forced moves,
then prepares all repeated histories from [169 small trees](trees.zst).
Both the mailbox and bitboard programs replay all 465 claims, totalling
12,350 tree nodes per checker when repeated histories are counted.
The [results](checked.tsv) give prefix, sign and tree size. Every sign
is positive relative to the side to move.

The [scout measurements](gpu.tsv) record whole discovery batches.
They include trials outside the final cut. For the first batch the
checked White strategies began after a forced capture and were then
wrapped with that move to start at White's turn. The batch labels
`d5fast`, `firstgpu` and `abgpu` cover the two orders through move 14.
`kagpu`, `twgpu` and `qcrit` cover the king line through move 16.
The last four batches explore 16...Kd8 and alternatives. Replay
uses neither the GPU nor any endgame tables.
