# A Black win against 29.a4 after 28.Rh2 gxh2

In [the 1.c4 c6 line](../../../), **Black wins after 28.Rh2 gxh2 29.a4** by playing **29...f5**. The [strategy](a4.zst) covers all 18 White replies. It passed both full-history checkers with [2,807,149 distinct states, 1,801,379 Black decisions and a maximum continuation of 178 plies](a4.sign).

This raises the coverage after 28...gxh2 from 14 to **15 of 19** White choices at this checkpoint. The four open choices here are 29.a3, 29.Ra1, 29.Rg1 and 29.Kc2. The [earlier 28.Rg4 proof](../rh2/) is on a different branch.

```text
After 29.a4               After 30...hxg1=B

8  . . k . . . r .        8  . . k . . . r .
7  . . . . p p . n        7  . . . . p . . n
6  . . . . . . . .        6  . . . . . . . .
5  . . . . . . . P        5  . . . . . p . P
4  P . . . . . . .        4  P . . . . . . .
3  . . K . . . . .        3  . . K . . . . .
2  . . . . . . . p        2  . . . . . . . .
1  . . R . . . . .        1  . . . . . . b .
   a b c d e f g h           a b c d e f g h
```

## Recheck without search, tables or network

Run from the repository root on Linux. Each replay requires a new output directory.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/last
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/a4.sh" "$t/week" "$t/a4"
bash "$d/replay.sh" "$t/week" "$t/bxd4"
bash "$d/knight.sh" "$t/week" "$t/knight"
```

The first replay independently checks the complete strategy against 29.a4 from the exact opening history. The second checks [four Bxd4 branches](outcomes.tsv) and [20 smaller wins](support.tsv) in several move orders. The third checks [one knight move against four king moves](knight.tsv) under 29.a3. All outcomes are signed relative to the side to move. Counts across these sets overlap.

## How the difficult reply fell

[Earlier work](../../../search.tsv) settled 17 replies after 29.a4 f5. The remaining 30.Rg1 allows Black to capture the rook and promote to a bishop. After 30...hxg1=B, White has ten choices. Five small trees in the support file cover 31.Kc4, Kd3, Kd2, h6 and a5. The other five took different methods.

| White | Black | Method |
|---|---|---|
| 31.Kd4 | Bxd4 | Four-piece search followed by explicit completion |
| 31.Kb4 | Kc7 | Seven direct trees and two completed subtrees after 32.Ka3 and Kb3 |
| 31.Kc2 | Rg3 | Eight direct trees and two completed subtrees after 32.Kb1 and Kc1 |
| 31.Kb3 | Ng5 | A single four-piece proposal followed by full completion |
| 31.Kb2 | Ng5 | Direct finite tree after testing the same move as against Kb3 |

At 31.Kb2, [two attempts](king-search.tsv) capped at 110 million and 146 million slots failed to find a complete proposal. Giving the [tree search](splits.tsv) the move ...Ng5 directly yielded a 66,396-node win in 2.14 seconds. This comparison includes different algorithms and starting information. It suggests testing a successful sibling move before increasing a search budget. The same move won against Kb2, Kb3 and Kc2 after 29.a3 f5 30.Rg1 hxg1=B, but **31.Kb4 Ng5 lets White win**. The latter result rules out only ...Ng5 against that move.

## Experiment log

Suffixes start immediately after 28...gxh2. The [split runs](splits.tsv) invoked the native split search with `WDL_PIECES=0 split HISTORY black 19600000 14 4 1 GAPS`. A partial row reports child coverage only. The four additional support batches started one move earlier at Rg1 with 15.5 million slots. The pilot in `bench/deterministic/week/recovery/strike/ten-g3/pilot/` searched to four pieces, using `WDL_PIECES=6 PILOT_PRUNE=6 PILOT_SIDE=black` and `PILOT_SIGN=1` for Black-to-move roots or `-1` for White. [Bxd4 searches](bxd4-search.tsv) and [king searches](king-search.tsv) include unsuccessful attempts. Their archived [Bxd4 proposals](bxd4-plan.zst) and [king proposals](king-plan.zst) contain paths for the completion step only.

[King completion](king-complete.tsv) used depth 14. At 32.Ka3 the first pass deferred 61 decisions. The second pass supplied the unfinished stream through `PILOT_RESUME_MOVES` at reset depth 28. It filled the holes in 753,222 more guide steps. [Bxd4 completion](bxd4-time.tsv) includes the two roots that required splitting White's a3, a4 and h6 advances. Every final stream was independently replayed. The array and bitboard verifiers also replayed the joined 29.a4 result.

[Final assembly](a4.time) records operation, wall seconds, user seconds and peak KiB after the root label. Fresh replay times for [29.a4](a4-replay.time), [Bxd4](replay.time) and [the knight test](knight.time) use the same three measurements. These are single observations under shared machine load. The join consumed earlier answers and the timings do not represent a cold solve of 29.a4.
