# 8.d4 defeats 7...f6

White wins after either of these antichess histories. Both independent verifiers replayed the [same certificate](strategy.zst) from each history.

```text
1.c4 b5 2.cxb5 d6 3.Qa4 Na6 4.Qxa6 Bxa6 5.bxa6 Qb8 6.b3 Qxb3 7.axb3 f6
1.c4 b5 2.cxb5 d6 3.Qa4 Ba6 4.Qxa6 Nxa6 5.bxa6 Qb8 6.b3 Qxb3 7.axb3 f6

8  r . . . k b n r
7  p . p . p . p p
6  P . . p . p . .
5  . . . . . . . .
4  . . . . . . . .
3  . P . . . . . .
2  . . . P P P P P
1  R N B . K B N R
   a b c d e f g h
White to move
```

Together with [twelve earlier strategies](../a6/) and [two more using 8.Nf3](../rc8/complete/), White beats **15 of 18** Black replies to 7.axb3. The remaining candidates are **7...c5, 7...Kd7 and 7...Kd8**. This does not settle 3.Qa4 or change the four verified first replies after 1.c4.

## Where splitting helped

The search under 8.d4 had to cover 17 legal replies. One difficult continuation went

```text
8...Kd7 9.Bg5 fxg5 10.g4 Kc8 11.Na3 Kb7 12.axb7
```

After 12...d5 13.bxa8=K g6 or 12...g6 13.bxa8=K d5, White has two non-royal kings. Both lines require 14.Kxa7. They share 32 source strategies. A difficult line continues

```text
14...e5 15.dxe5 Bxa3 16.Rxa3 Nf6 17.exf6 Ra8 18.Kxa8 d4 19.Kb7
```

A [direct search](direct) after 18...d4 exhausted 77 million slots without a strategy. Searching each of 23 legal White moves ([A](worker0.tsv), [B](worker1.tsv), [C](worker2.tsv), [D](worker3.tsv)) separately at 28 million slots per move produced a verified win with 19.Kb7. The subproof alone covers 2,682,447 distinct states. This is evidence for splitting a stalled position, with a larger aggregate budget. It does not establish a speedup at equal cost or uniqueness of the move.

## Archive and measurements

The [116 source results](inputs) give the full UCI history prefixed by x, result from the side to move, expanded nodes, distinct states, White decisions and maximum remaining plies. The [148 placements](manifest) include both move orders above. The [merge](log) took 13.24 seconds and produced a strategy with **6,917,497 distinct states, 4,281,765 White decisions and at most 212 further plies**. The [array](array) and [bitboard](bits) checks took 17.09 and 58.83 seconds respectively for both histories on a shared GB10. The time files give elapsed seconds, user CPU seconds, peak RSS in KiB and exit status. These timings exclude discovery.

The complete parent strategy is archived. Replaying it requires neither the component files nor endgame tables. From the repository root on Linux with Bash, GNU tools, C++23, SQLite and zstd development headers and the zstd CLI, run

```bash
w=bench/deterministic/week
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$w/routes/shallow/f6/replay.sh" "$t/white" "$t/replayed"
```

A [fresh archive replay](replayF.time) including codec compilation on another shared GB10 took 81.60 seconds.
