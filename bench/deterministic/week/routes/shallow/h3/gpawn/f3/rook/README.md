# The shared rook line has one remaining unclassified White reply after ...e5

After [the two f-pawn routes](../README.md), **...e5 wins for Black
against 17 of 18 legal White replies in this sample**. Only **d4**
remains open. No win for Black follows yet. The other gap after
13.g4 g5, namely 14.Kd1, is outside this experiment.

These two lines follow either capture order on moves six to eight.
Move numbers below use the longer line. Subtract one from move 17
onward when arriving via 14.f4.

```text
13.g4 g5 14.f3 Rh8 15.f4 gxf4 16.g5 Rd8 17.Kf2 e5
13.g4 g5 14.f4 gxf4 15.g5 Rd8 16.Kf2 e5

8  . . . r . . . .
7  . . . . . p . p
6  . . k p . . . .
5  . . . . p . P .
4  . . . . . p . .
3  . . . . . . . .
2  . P . P P K . .
1  . N B . . B N .
   a b c d e f g h
```

White to move. The [earlier sample](../../README.md) covered 14 replies.
We replayed those trees and three new Black strategies at all four
complete histories, including the two with the extra rook move.

| White | Black proof states | Black decisions | Longest continuation in plies |
|---|---:|---:|---:|
| 18.Ke3 | 3,464,668 | 2,175,895 | 176 |
| 18.Kg3 | 2,648,304 | 1,663,035 | 176 |
| 18.g6 | 32,198 | 16,545 | 86 |

## The critical line

After **18.d4** both captures are forced. The next decision is Black's.

```text
18.d4 exd4 19.Bxf4

8  . . . r . . . .
7  . . . . . p . p
6  . . k p . . . .
5  . . . . . . P .
4  . . . p . B . .
3  . . . . . . . .
2  . P . . P K . .
1  . N . . . B N .
   a b c d e f g h
```

White wins after five of the 21 Black choices, namely **Kb5, d5, Rb8,
Re8 and Rg8**. We tested two directions for a deeper search.

* **19...d3** forces White to choose between Bxd6 and exd3. Black wins
  after Bxd6. After **20.exd3**, White already wins against seven of
  the 20 Black replies. **20...h6** survives this test. White can play
  Bxd6, which loses, or **21.gxh6**, after which eight of 18 Black
  replies are ruled out here. These counts describe this sample only.
* **19...Kc5, Kc7, Kd5 or Kd7** all force **20.Bxd6**. All four kings
  can recapture on d6. The rook can also recapture except after Kd7.
  **20...Rxd6 21.g6** wins for White in the Kc5 and Kd5 lines. We have
  no verdict here for that rook choice after Kc7.

The four **20...Kxd6** continuations reach this common position.

```text
8  . . . r . . . .
7  . . . . . p . p
6  . . . k . . . .
5  . . . . . . P .
4  . . . p . . . .
3  . . . . . . . .
2  . P . . P K . .
1  . N . . . B N .
   a b c d e f g h
```

The Black strategy after **21.Ke3** covers 3,032,866 states. Together
with eleven smaller Black wins, this leaves **21.b3, 21.Kf3, 21.Kg2,
21.Nh3 and 21.g6** to investigate. The verifier checks every strategy
at each of the 16 arrival histories. Any one of those five White tries
could still defeat the king recapture.

## Replay

From the project root on Linux, use Bash, a C++23 toolchain, SQLite
and zstd development files and the zstd CLI. Independent verification
uses no WDL files, network access, search jobs or GPUs.

```bash
week=bench/deterministic/week
d=$week/routes/shallow/h3/gpawn/f3/rook
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/tools"
bash "$week/recovery/pawn/nh4/build.sh" "$t/tools" "$t/tools/white"
JOBS=2 bash "$d/replay.sh" "$t/tools" "$t/check"
JOBS=4 bash "$d/later/replay.sh" "$t/tools" "$t/tools/white" "$t/later"
```

Both scripts accept JOBS equal to 1, 2 or 4. The default is 1.
The first regenerates every reply after ...e5 and requires 17 signed
Black wins plus the single missing move d4. The second checks the
specific later claims. Each verified strategy must agree under the
mailbox and bitboard rules engines. In the sign files +1 means a win
for the player to move and −1 means a win for the opponent. A fresh
output directory is required for each run. The files `from-f3` and
`from-f4` give the first capture order's ready-to-search keys before
...e5. The replay reconstructs both keys independently.

## Search and measurements

We split the three previously uncovered king and pawn replies and d4
into separate native pilot runs. All used profile 14, scale 0, cutoff
four and a 38-million-slot limit. Only d4 exhausted that allocation.
Later trials alternated between Black candidates and White counters.
A failed search remains unknown. A proof number by itself establishes
no result.

* `pilots.tsv` records all 37 attempts in the [pilot format](../README.md).
  An exit code of zero identifies an extracted proposal. Only the
  replayed artifacts above support the reported results.
* `splits.csv.zst` records 1,931 branch trials in the [split format](../../README.md).
  Repeated inputs at different budgets or for the opposite side count
  as separate trials. These are adaptive experiments, unsuitable as a
  hardware comparison.
* The text files beside the archived DAGs contain the pilot configuration,
  search diagnostics, completion statistics and individual verification
  timings. The `*.time` sections list wall seconds, CPU user seconds,
  peak resident KiB and exit code.

To regenerate a strategy from the archived proposal, build the optional
pilot with Cargo and set WDL to your local table directories. The
corresponding script requires both independent checks.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
export WDL=/path/to/tables:/path/to/more
bash "$d/generate.sh" g5g6 "$t/tools" "$t/pilot" "$t/g6"
bash "$d/later/generate.sh" kc5 "$t/tools" "$t/tools/white" "$t/pilot" "$t/kc5"
```

The first generator accepts f2e3, f2g3 and g5g6. The later experiment
accepts kc5 for White's g6 counter or ke3 for Black's 21.Ke3 reply.
Set FRESH=1 to rerun the proposal search. The recorded trials used
prune six, reset depth 50, a 511-ply path limit and a cap of 123
million completion calls. Different available tables can change the
result or prevent completion.

Fresh searches for g5g6 and kc5 on the original worker regenerated
the published DAGs byte for byte. The timing logs cover the original
attempts. Repeating a verification at other arrival histories incurs
additional work.
