# An exchange of rook captures in 3.Qc2

**Three positions the proposed Black strategy needed to win are White wins.** This invalidates that continuation after 7.exf3. Black has other choices. We followed the wins back to two White moves on move 12 and checked five of the seven replies. Each White move has one remaining obstacle.

```text
1.c4 b5 2.cxb5 d6 3.Qc2 Bb7 4.Qxh7 Rxh7 5.f3 Rxh2
6.Rxh2 Bxf3 7.exf3 Nc6 8.bxc6 Qc8 9.Ba6 Qxa6
10.Rh8 Qxa2 11.Rxg8 Qxb1

White to play on move 12         Shared board after White’s 13th
8 r . . . k b R .                8 r . . . k R . .
7 p . p . p p p .                7 R . p . p p p .
6 . . P p . . . .                6 . . P p . . . .
5 . . . . . . . .                5 . . . . . . . .
4 . . . . . . . .                4 . . . . . . . .
3 . . . . . P . .                3 . . . . . P . .
2 . P . P . . P .                2 . P . P . . P .
1 R q B . K . N .                1 . . q . K . N .
  a b c d e f g h                  a b c d e f g h
```

The capture sequence **12.Rxa7 Qxc1 13.Rxf8** reaches the same board as **12.Rxf8 Qxc1 13.Rxa7**. This permits a single compressed proof to do two jobs. We compared both board records including the clock and independently rechecked the same moves under both opening histories. The resulting strategy covers 5,132,212 distinct states at the shared board. Earlier positions still matter for repetitions.

| White choice | Black reply | Verified result for White | States from after the reply |
|---|---|---|---:|
| 12.Rxa7 | Qxb2 | Win | 198,325 |
| 12.Rxa7 | Qxc1 | Win via 13.Rxa8, also via 13.Rxf8 | 3,557,110 via 13.Rxa8 |
| 12.Rxa7 | Rxa7 | Unknown | |
| 12.Rxf8 | Qxa1 | Win | 2,054,807 |
| 12.Rxf8 | Qxc1 | Win via 13.Rxa7 | 5,132,213 |
| 12.Rxf8 | Kxf8 | Win via 13.Rxa7 | 3,114,826 |
| 12.Rxf8 | Qxb2 | Unknown | |

The [two pending positions](replay.sh) are alternatives. Either verified White win would suffice to refute **11...Qxb1** along this history. Neither would settle 7.exf3 or 1.c4 by itself.

## Independent replay

Run on Linux with Bash, C++23, Cargo, zstd and the [week dependencies](../../../). A pilot build provides White versions of the independent array and bitboard checkers. Replay uses no GPU, proof library or endgame tables.

```bash
w=bench/deterministic/week
d=$w/routes/merge/rook
p=$w/recovery/strike/ten-g3/pilot
t=$(mktemp -d)
bash "$w/build.sh" "$t/week"
bash "$p/build.sh" "$t/pilot"
bash "$d/replay.sh" "$t/pilot/white" "$t/week" "$t/check" >"$t/observed"
cmp "$d/replay.parents" "$t/observed"
```

On one GB10 the [replay](replay.time) took 46.85 seconds and peaked at 1,011,072 KiB including rank decoder compilation. The [five parent checks](replay.parents) show full history, outcome for the side to move, unfolded visits, distinct states, winning choices and maximum remaining plies. Counts overlap across histories.

## What worked

The original search tried to establish Black wins for all three of the following histories from one [7.exf3 plan](../). A failed search offered a clue about the opposite side. We searched again explicitly for White, completed the move choices and validated each witness. A search failure alone gives no verdict.

| File prefix in [data](data/) | Suffix starting on move 12 | Slots | Profile, scale |
|---|---|---:|---|
| 36 | Rxa7 Qxc1 Rxa8 | 69,000,000 | 13, 4 |
| 37 | Rxa7 Qxc1 Rxf8 | 69,000,000 | 13, 4 |
| 38 | Rxf8 Kxf8 Rxa7 | 69,000,000 | 13, 4 |
| b2 | Rxa7 Qxb2 | 44,700,000 | 14, 5 |
| a1 | Rxf8 Qxa1 | 42,000,000 | 13, 4 |

We used the four-piece pilot, pruning level 6 and the local WDL guide. The first completion pass allowed 135 million steps with reset depth 14. For 37 and 38 the partial stream was resumed at depth 28 with 130 million steps. Six decisions in 38 remained deferred. Depth 54 resolved them with a 121-million-step ceiling. Both final checks start from the original opening.

Each `.key` identifies one full history. The `.trace` contains pilot counters. In `.times`, the fields are file prefix, stage, elapsed seconds, CPU user seconds, peak KiB and exit status. Exit 3 means an incomplete checkpoint here. The `.zst` files contain compressed indices of legal winning moves. The `.pack` rows record states, choices and forced choices. Neither the pilot nor its table probes are trusted in replay.
