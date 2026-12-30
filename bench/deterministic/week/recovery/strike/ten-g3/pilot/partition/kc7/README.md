# 29.Kc7 against two king moves

In the [28.Rxh3 endgame](../../../../../../alternatives/bc6/overlap/ne7/king/h5/), consider **28...Kg7 29.Kc7**. White wins against **29...Kf6** and **29...Kg6**, playing **30.e4** in each case. The [full histories](result.tsv) include the earlier promotion to a king. Other Black replies to 29.Kc7 have to be checked separately.

| Black move | States | White choices | Maximum further plies | Seconds to verified result | Peak KiB |
|---|---:|---:|---:|---:|---:|
| Kf6 | 1,944,170 | 1,239,880 | 172 | 62.10 | 1,016,320 |
| Kg6 | 2,051,546 | 1,316,855 | 172 | 51.31 | 935,296 |

Ranks 0 and 1 used four-piece exits with 18.3 million slots, 19 million completion steps and profile 14, scale 5. Ranks 2 and 3 tried the same respective moves with five-piece exits, 29.7 million slots, 19.3 million completion steps and profile 13, scale 6. Both latter pilots proposed strategies. Their completion stages ran out of steps in 113.85 and 82.49 seconds. See `cut5-*` for the pilot counters, last log lines and timing. This comparison varies several parameters and the available tables.

## Verify

Follow the [parent build commands](../#reproduce-on-linux). Independent replay took [24.79 s](replay.time) without tables. The resulting streams are `1.dag` after ...Kf6 and `2.dag` after ...Kg6.

```bash
bash "$d/kc7/replay.sh" "$t/white" "$t/kc7"
```

To regenerate from the positions with the pilot and local tables in `WDL`, run the following on the respective rank, setting `i` to 0 or 1.

```bash
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1
read -r key pieces slots steps profile scale <"$d/kc7/request$i"
bash "$p/run.sh" "$t/pilot" "$key" "$t/king-$i" "$pieces" "$slots" "$steps" "$profile" "$scale"
```
