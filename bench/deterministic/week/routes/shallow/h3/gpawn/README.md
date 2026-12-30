# After 9...Kd7, which Black plans survive the g-pawn pushes?

**Both 13.g3 and 13.g4 remain open.** These results rule out two further
Black plans. White can force a win after **13.g3 Kc5** and **13.g4 Rg8**.
Black can force a win on the specific **17.Na3** line below, while White
still has another option at that turn.

We use the two move orders from [the 6.h3 study](../README.md). Start at
the normal initial position and follow the common continuation after
either line on moves six through eight.

```text
1.c4 b5 2.cxb5 d6 3.Qa4 Nc6 4.bxc6 Nh6 5.Qxa7 Rxa7
6.h3 Bxh3 7.Rxh3 Rxa2 8.Rxa2
6.h3 Rxa2 7.Rxa2 Bxh3 8.Rxh3
8...Qa8 9.Rxa8 Kd7 10.Rxh6 Kxc6 11.Rxd6 cxd6 12.Rxf8 Rxf8

8  . . . . . r . .
7  . . . . p p p p
6  . . k p . . . .
5  . . . . . . . .
4  . . . . . . . .
3  . . . . . . . .
2  . P . P P P P .
1  . N B . K B N .
   a b c d e f g h
```

White to play. Each legal Black choice after 13.g3 or 13.g4 is counted once
per position here. We replay **both** full preceding histories, including
the queenside captures. The 10 White wins in the earlier sample are checked
again. With the two new wins, this package excludes 4 of 23 Black moves
after 13.g3 and 8 of 23 after 13.g4. No verdict follows for the others.

## Where a Black proof still needs work

We generated all 560 legal White moves after the 36 Black replies still
in contention at the start. Small independent searches proved 348 of
these histories for Black. We kept the exact sign of every accepted
strategy in the subsequent splits, including wins for the opposite side.

| Black choice | Black wins among White replies | Remaining White moves in this sample |
|---|---:|---|
| 13.g3 Ra8 | 11/16 | Na3, Kd1, f3, f4, g4 |
| 13.g4 Ra8 | 11/16 | Na3, Kd1, f3, f4, g5 |
| 13.g3 h5 | 13/16 | Kd1, f3, f4 |
| 13.g4 g5 | 12/15 | Kd1, f3, f4 |

The two pawn moves leave the same three move names. The boards differ.
To investigate **13.g4 g5 14.f4**, we used the forced capture **14...gxf4**.
Here Black has wins against 14 of 15 replies. Only **15.g5** remains.
Two different Black continuations then reduce the main problem to
one deeper White choice apiece.

* **15...e5** covers 14/15, leaving **16.d3**. On that branch White
  already has wins against 16 of 21 Black replies, with Kd7, e4, f3,
  Rg8 and h6 left.
* **15...h5 16.gxh6 e.p. Ra8** covers 14/15, leaving **17.Kf2**.
  The knight sacrifice **17.Na3** is among the verified Black wins.
  If **17.Kf2 e5**, Black has 15 of 18 replies covered. The missing
  moves are **18.Na3, 18.d3 and 18.Ke3**. A later Na3 cannot be
  credited using the earlier proof.

The other candidate moves **15...Kb6**, **15...Kd5** and **15...Rd8**
each leave only **16.Kf2** among 15 replies in this sample. They lead
to different positions. No unresolved branch is counted as a draw.

The optional join test chooses one of the first two continuations at
a time. It walks the assembled Black strategy from **13.g4 g5** in
the first capture order. The two joins visited 705,488 and 5,180,133
states respectively. Both stop at **three gaps** comprising **14.Kd1**,
**14.f3**, and one of **16.d3** or **17.Kf2**. Neither produces a
parent certificate. Counts of checked children measure coverage of
these specific plans only. They give no reliable time estimate.

## Verification

From the project root on Linux, use Bash, a C++23 toolchain, SQLite and
zstd development files and the zstd CLI. Verification uses no tablebase,
GPU, network, live database or search. Supply fresh output directories.

```bash
week=bench/deterministic/week
d=$week/routes/shallow/h3/gpawn
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/tools"
bash "$week/recovery/pawn/nh4/build.sh" "$t/tools" "$t/tools/white"
bash "$d/replay.sh" "$t/tools" "$t/tools/white" "$t/check"
bash "$d/cuts.sh" "$t/tools" "$t/check"
```

Set `PARALLEL=1` on the replay command to run both capture orders
concurrently. The mailbox and bitboard implementations must agree on
every record at each history. The replay includes 1,581 new exact trees
in `trees.zst`, the ten prior records, and the five DAGs in `checked.tsv`.
The latter all have sign +1 for the mover. The DAG records give the label,
history, sign, expanded node count, unique states, decisions and maximum
remaining plies. Their unique state counts are as follows.

| Label | Final moves | Winner | States |
|---|---|---|---:|
| kc5 | 13.g3 Kc5 | White | 1,098,567 |
| rg8 | 13.g4 Rg8 | White | 3,837,367 |
| kf2 | 14...gxf4 15.Kf2 | Black | 678,273 |
| g6 | 15...e5 16.g6 | Black | 35,168 |
| na3 | 16...Ra8 17.Na3 | Black | 4,650,600 |

The replay regenerates legal moves for the selected screens, validates
their exact keys and compares the computed summary to `summary.tsv`.
The full output in `$t/check/coverage` lists each screened parent, number
of legal moves, verified Black wins, verified White wins and unclassified
moves in coordinate notation. The same child is never counted twice.
The separate join test checks the exact three unresolved histories in each
candidate plan. A successful test confirms those gaps are still present.

## Discovery inputs

`trials.csv.zst` has 2,417 records. Each starts with the history, search
side, slot budget, profile, scale and split height. The remaining fields
are expanded, used, kept, pending and elapsed seconds, as printed by
`jobs/split`. Three searches stopped at a prefix repetition and carry
that diagnostic in place of statistics. These are excluded from all wins.
The deeper screens were selected after earlier results. This is an
adaptive search, unsuitable for a CPU/GPU speed comparison.

To repeat one screen, read its first six fields and use
`"$t/tools/jobs/split" "$key" "$side" "$slots" "$profile" "$scale" "$height" open`.
Keep only an exact root row and run both checkers before using it.
Rows for descendants in the output do not settle their parent.

The optional pilot experiment requires Cargo and local antichess tables.
Replace the example table directories with your own. It tries an archived
proposal by default. Set `FRESH=1` to search from scratch using the label,
engine, winner, mover sign, cutoff, slots, profile and scale in
`parameters.tsv`. Different tables can change the trajectory or prevent
completion. All final checks are independent of those hints.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
WDL=/path/to/tables:/path/to/more bash "$d/generate.sh" g6 \
    "$t/pilot" "$t/tools" "$t/tools/white" "$t/sample"
```

We used a four-piece cutoff, prune 6, then packed completion with
reset depth 50 and up to 123 million calls. For `rg8` and `na3`
the first pass deferred 161 and 133 positions. Resuming the unfinished
move streams with reset depth 91 and up to 43 million calls completed both.
The raw logs in `dag/` retain those diagnostics, including missing DTZ
hints. Timing rows give wall seconds, user CPU seconds, peak resident KiB
and exit code for that step. They exclude separate transfer and packaging.
