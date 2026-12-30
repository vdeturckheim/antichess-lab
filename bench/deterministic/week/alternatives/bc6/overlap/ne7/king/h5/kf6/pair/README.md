# Two move orders win with different clocks

The [knight trade](../hold/) after **28...Kf6 29.Ne2** has two open defenses. This result concerns a continuation of **29...Kg6 30.Nd4 exd4 31.exd4 g4 32.Rh8 Kg7**. Here White can win in either move order.

```text
1K5R/6k1/8/8/1N1P2p1/8/8/8 w - - 2 33
```

| Line | Halfmove clock after White's 34th |
|---|---:|
| 33.Kc7 Kxh8 34.d5 | 0 |
| 33.d5 Kxh8 34.Kc7 | 1 |

The king capture of the rook is compulsory. The same board results, but the pawn move resets the clock at a different time. We verified the two full histories separately. Both use the [same remaining strategy](13.zst) with 2,738,788 states, 1,661,257 White decisions and a maximum of 148 plies counted from move 33. A different clock can invalidate a borrowed proof. This test found both safe. Other Black continuations after 32.Rh8 still need to be covered.

## Replay without tables

From the repository root on Linux with C++23 and zstd, use a new scratch directory. The [replay script](replay.sh) decodes the strategy and runs the array and bitboard checkers. It then exchanges just the first two White choices, regenerates all Black replies and repeats both checks. The archive number 13 refers to the starting position in this batch, independent of the stream numbers in the parent study.

```bash
week=bench/deterministic/week
d=$week/alternatives/bc6/overlap/ne7/king/h5/kf6/pair
t=$(mktemp -d)
mkdir "$t/checkers"
bash "$week/shortcut/build.sh" "$t/checkers/jobs"
bash "$week/recovery/pawn/nh4/build.sh" "$t/checkers" "$t/checkers/white"
bash "$d/replay.sh" "$t/checkers/white" "$t/replayed"
```

## Discovery

We seeded the [completion guide](../../../../../../../../recovery/strike/ten-g3/pilot/) with 33.Kc7, then [resumed](../../../../../../../../recovery/strike/ten-g3/pilot/RESUME.md) the partial decision stream as more [antichess tables](https://tablebase.lichess.ovh/tables/antichess/) became available. The first pass had 515 deferred exits. After adding KKNvKP WDL, 12 remained. The final pass used additional pawnless tables, including KNvKN and KKNvR, and permitted a deeper search for a reset. The [three passes](stages.tsv) took 99.00 seconds combined on a shared GB10 CPU. The two checks for the first move order took another 12.90 seconds. This excludes downloads, packaging and testing the alternative move order. The final proof contains moves and requires no table labels.
