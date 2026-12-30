# Counterplay after 18.Nd6 and 18.Na3

At the [18.Kb4 cut](../kb4/), 18.Nd6, 18.Na3 and 18.Na7 were open.
This package leaves those three moves open and gives smaller sets of
candidate replies on two of them. All counts apply separately on the
four histories from the earlier cut.

| Position | Proven winner of listed count | Coverage | Remaining moves |
| --- | --- | ---: | --- |
| 18.Nd6 Bxd6 | Black | 15/18 | 19.Kb2, Kc2, Kd2 |
| 18.Na3 | White | 16/20 | 18...e5, Ke7, Ne7, Rh3 |
| 18.Na3 Rh3 19.gxh3 | White | 10/13 | 19...e5, Ke7, Ne7 |
| 18.Na3 Ne7 | Black | 16/22 | 19.Nc1, Nd4, Nb5, Nc2, Nb1, Kb4 |

Under 18.Nd6 the capture is compulsory. The first line narrows the
replies that can still save White. Under 18.Na3, Black can still
choose any of four unrefuted moves. The last row explains why one
of those moves deserves further investigation. The two middle
rows are different boards despite the same three remaining Black
moves when excluding the rook sacrifice.

## Replay

Use Linux with the same week binaries as [the earlier test](../kb4/).
From the repository root run

```sh
d=bench/deterministic/week/alternatives/bc6/joint/d5/next
bash "$d/replay.sh" "$WEEK_BIN" new-next
```

The script reruns the earlier cut. It then generates legal replies,
checks both compulsory moves and compares the exact set differences
with each stated list of holes. The [46 trees](trees.zst) and
[11 DAGs](moves.zst) use the same TSV formats as the previous test.
Each row proves victory for the **player to move**. The two generators
independently replay every tree and DAG from each full opening
history. This gives 184 tree checks and 44 DAG checks per generator.
The [DAG counts](stats.tsv) refer to the first history.

## Finding the choices

* 18.Kb4 cxb4 19.Nd6 Bxd6 and 18.Nd6 Bxd6 19.Kb4 cxb4 reach the same
  board. Replacing the first Black choice of the old 19.Nd6 stream
  with c5b4 gives a strategy with 104,594 states. Checking the old
  stream unchanged under the new history failed at the first move.
* Two short choices can move the king to c4 after 18.Nd6 Bxd6.
  19.Kb3 c4 20.Kxc4 and 19.Kd3 c4 20.Kxc4 have matching
  18,323-state results. After 19.Nc1 the pilot started after
  19...c4 20.Kxc4. After 19.Ng1 it started after
  19...Bg3 20.fxg3 c4 21.Kxc4. The supplied streams include those
  forced replies.
* The [ten new pilot requests](pilots.tsv) use columns for history,
  piece count, slots, steps, profile and scale. They can be retried
  with [the pilot](../../../../../recovery/strike/ten-g3/pilot/)
  under `PILOT_SIDE=black PILOT_SIGN=1 PILOT_PRUNE=6` and local tables.
  The short trees came from a separate GPU scout. The tables and
  search order need not reproduce a specific proposal. The frozen
  inputs reproduce the stated evidence without either dependency.
* A White search after 18.Na3 Ne7 returned a disproof number of
  zero at profile 13, scale 8 and a five-piece cutoff. That search
  can exclude moves on hints, cycles and depth bounds. Trying to
  reverse its choices produced a cyclic strategy with unresolved
  states. No conclusion about 18...Ne7 follows from that search.
