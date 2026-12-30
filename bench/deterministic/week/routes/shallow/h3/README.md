# The 6.h3 route after 3.Qa4 Nc6

**6.h3 remains open.** In the line below, Black can win only by choosing
**8...Qa8**. All 15 alternatives lose. White can reach this position against
either Black move on turn six.

```text
1.c4 b5 2.cxb5 d6 3.Qa4 Nc6 4.bxc6 Nh6 5.Qxa7 Rxa7
6.h3 Bxh3 7.Rxh3 Rxa2 8.Rxa2
6.h3 Rxa2 7.Rxa2 Bxh3 8.Rxh3

8  . . . q k b . r
7  . . p . p p p p
6  . . P p . . . n
5  . . . . . . . .
4  . . . . . . . .
3  . . . . . . . R
2  R P . P P P P .
1  . N B . K B N .
   a b c d e f g h
```

Black to move. Capitals are White. Both move orders are checked from the
initial board, including all preceding positions. White chooses the rook
capture in each line. The conclusion is conditional on these earlier
moves. Neither color has a proof here from 6.h3.

## After 8...Qa8 9.Rxa8

This first set rules out nine of the 13 legal Black replies. The four
remaining candidates are 9...Kd7, 9...Nf5, 9...Ng4 and 9...Ng8.

| Black move | White proof states | White decisions | Further plies |
|---|---:|---:|---:|
| d5 | 1217619 | 762041 | 166 |
| e5 | 2336096 | 1478331 | 160 |
| e6 | 4665342 | 2925047 | 204 |
| Kd8 | 3309238 | 2081229 | 182 |
| f5 | 2403376 | 1492414 | 178 |
| f6 | 689599 | 391793 | 150 |
| Rg8 | 4185360 | 2651706 | 186 |

The table includes the larger DAGs. Two small trees prove the wins
against 9...g5 and 9...g6. State counts can overlap across different
proofs. Each counts one move order only.

## After 9...Kd7

Continue with **10.Rxh6 Kxc6 11.Rxd6 cxd6 12.Rxf8 Rxf8**. The [previous
study](../) covers 10/15 White moves here. In each remaining case we
tested all 23 Black moves in both directions. Twenty-nine Black moves lose
by a checked White strategy. The same Black move following different White
moves counts once per history.

| White move | Black replies losing | Unresolved replies |
|---|---:|---:|
| 13.Kd1 | 7 | 16 |
| 13.f3 | 5 | 18 |
| 13.f4 | 7 | 16 |
| 13.g3 | 3 | 20 |
| 13.g4 | 7 | 16 |

For Black, **13...Ra8** defeats 11/16 White replies after 13.g4 and
6/15 after 13.f4. Under 13.g4 Ra8 the five still to test more deeply
are 14.Na3, Kd1, f3, f4 and g5. None of the five White moves on turn
13 is settled. The [coverage file](coverage) lists the full prefix,
number of children with checked proofs, legal count and remaining moves.
Black moves at turns 8, 9 and 13 are excluded by White wins. At move 14,
White moves are excluded by Black wins.

## Verify on Linux

Use Bash, C++23, zstd and GNU coreutils from the repository root.

```bash
week=bench/deterministic/week
p=$week/routes/shallow/h3
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/shortcut/build.sh" "$t/tools/jobs"
bash "$week/recovery/pawn/nh4/build.sh" "$t/tools" "$t/tools/white"
g++ -std=c++23 -O3 bench/frontier/expand.cpp -o "$t/tools/jobs/expand"
JOBS=2 bash "$p/replay.sh" "$t/tools/jobs" "$t/tools/white" "$t/result"
```

The verifier checks the exact moves before the transposition, ties the
five open histories to [open.tsv](../open.tsv), replays every strategy
from both prefixes and compares every legal denominator. Setting JOBS=1
runs the histories sequentially. Both the array and bitboard engines
must agree. No WDL data, running services or GPU are required.

## Search notes

All runs used native tools on a shared GB10, with at most four low-priority
workers. Initial direct Black searches on the five targets each exhausted
69.4M slots at cutoff 4, profile 13 and scale 4. We then enumerated earlier
Black alternatives and searched the other side as well. A nonzero proof
number, a cutoff, a table hint or a deferred completion proves nothing.

* [Pilot diagnostics](pilot.tsv) give key, engine, side, requested sign,
  table cutoff, slots, profile, scale, root PN and DN, expansions, slots
  used, reused entries, probes, hits, elapsed seconds, CPU seconds, peak
  KiB and exit code. A successful pilot only supplies proposed choices.
* [CPU splits](split.tsv) give target, slots, profile, scale, key, expanded
  nodes, slots used, retained trees, pending tasks and seconds. The split
  height is eight. Use `"$t/tools/jobs/split" KEY SIDE SLOTS PROFILE SCALE 8 gaps`.
  We retained a shortest serialized strategy among duplicate positive hits.
* [Completion and verification](stages.tsv) lists Black move, phase, elapsed
  seconds, user CPU seconds, peak KiB and exit code. The historical stages
  used reset depths of 14, 28, 56, 56 and 91, respectively, for finish,
  retry, third, fourth and fifth. For e6, f6 and Rg8, finish used depth 50.
  A deferred stage was resumed from its recorded moves or stream prefix.
  Local WDL and DTZ files guided completion. These files are unnecessary
  for independent replay.

For an optional fresh attempt using your own table directories, build the
[pilot](../../../recovery/strike/ten-g3/pilot) with Rust, Cargo and C++23.
The helper uses the archived pilot plan by default. Set FRESH=1 to regenerate
the plan. Its standard depth sequence is 14, 28, 56, 91 with a 150M-call
limit per stage. Different table coverage or schedules may yield a different
strategy or leave an unresolved position. The helper requires both winning
checks before accepting a result.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
WDL=/path/to/local/tables bash "$p/generate.sh" d6d5 "$t/pilot" "$t/new"
```
