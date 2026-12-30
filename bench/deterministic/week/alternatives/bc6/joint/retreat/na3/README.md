# One Black strategy after eight routes to 19.Na3

The [preceding experiment](../) leaves two knight retreats in the
11...d5 branch. From the position after 16...Kd8, both **17.Nb1**
and **17.Nc2** can reach the same board after 17...Nh6 18.d6 exd6
**19.Na3**. Black now has a checked win by **19...Kd7**.

```text
3k1b2/1p3pp1/3p3n/8/2K5/N3P2P/5P2/5B2 b - - 1 19
```

One of the eight histories is

```text
1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5 9.Kc3 Qc7 10.Na3 Qxh2
11.Rxh2 d5 12.Rxh7 Rxh7 13.cxd5 c4 14.Kxc4 Rh3
15.Nxh3 Bxh3 16.gxh3 Kd8 17.Nb1 Nh6 18.d6 exd6 19.Na3
```

Switching the two captures on moves 12 and 13, the two sacrifices
on h3, and the two knight retreats gives eight distinct histories.
Replay repeats the proof under each prefix. The [parent archive](../)
together with this result covers 15/18 White moves after the b1
retreat and 17/20 after the c2 retreat, in each case following
18.d6 exd6. The remaining moves in each row are **19.Kc5, Kb4 and
Kd3**. The result here leaves the other 18th moves and earlier
branches open.

## How the search split worked

After 19...Kd7 the first scout pass proved 13 of 18 White choices.
CPU search settled four more. The hardest line was **20.Kc5 dxc5
21.Ba6 bxa6**. Both black captures are compulsory. There are eight
White choices now. Six had short certificates. The other two allowed
the following split.

* **22.Nb5 axb5** leaves just three white pawns. Four separate
  searches covered 23.f3, f4, e4 and h4.
* **22.Nc2 c4** gave two more routes to the same board after
  23.Na3 Bxa3 24.f3 Be7 or 23.Nb4 Bxb4 24.f3 Be7. The same
  three replies to 25.f4, e4 and h4 were used under both histories.
  The largest single candidate in the final assembly instead begins
  after 23.Nb4 Bxb4 24.h4 g5 25.hxg5. It covers 1,599,546 states.

[GPU measurements](gpu.tsv) include entire batches, including
exploratory branches. [CPU requests](request.tsv) list successful
cuts, recording history, endgame cutoff, slots, completion budget,
profile and scale. These used the [pilot](../../../../../recovery/strike/ten-g3/pilot/)
targeting Black, positive sign and six-piece pruning. The counts
describe search work and do not certify the result.

## Recheck

From the repository root with [week binaries](../../../../../build.sh),
Bash and zstd on Linux, run

```sh
d=bench/deterministic/week/alternatives/bc6/joint/retreat/na3
bash "$d/replay.sh" "$WEEK_BIN" new-na3
```

The mailbox and bitboard checkers independently validate the eight
histories. Both return the same [statistics](checked.tsv) for each
one, apart from the history itself. A single replay visits 1,676,604
states and uses 1,089,876 Black choices with a maximum height of
194 plies. The unfolded strategy would visit
242,151,548,747,075,054,803,872 nodes. Neither check needs endgame
tables. For reuse, the script leaves the verified streams and manifest
in `new-na3/cuts`.
