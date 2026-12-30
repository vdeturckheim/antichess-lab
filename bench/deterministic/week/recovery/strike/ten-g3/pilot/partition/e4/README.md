# Seven answers after 28...Kg6 29.e4

The [move 30 inventory](rh7/) refutes 23 of the 27 White alternatives after 29...g4. The [31.Kc7 follow-up](kc7/) checks eight of nine replies inside 29...g4.

In the [28.Rxh3 endgame](../../../../../../alternatives/bc6/overlap/ne7/king/h5/), White has a checked strategy against **all seven king moves** after **28...Kg6 29.e4**. The eighth reply, **29...g4**, remains outside these certificates. This is a candidate White strategy for this particular variation.

The [full histories](result.tsv) include White's promotion to a king. In antichess a rook may capture a king. Moving the black king onto the h-file leaves White a compulsory capture here.

| Defense | White choice | States | White decisions | Longest continuation, plies | Seconds | Peak KiB |
|---|---|---:|---:|---:|---:|---:|
| Kg7 | Kc7 | 2,659,613 | 1,706,557 | 184 | 85.69 | 1,295,360 |
| Kf7 | Kc7 | 1,588,520 | 1,017,804 | 172 | 40.33 | 694,080 |
| Kf6 | Kc7 | 1,745,176 | 1,112,107 | 172 | 42.83 | 966,144 |
| Kh5 | Rxh5 | 523,475 | 331,805 | 124 | 11.40 | 412,288 |
| Kh6 | Rxh6 | 1,665 | 989 | 50 | 0.10 | 396,800 |
| Kh7 | Rxh7 | 466,496 | 296,140 | 118 | 11.30 | 484,096 |
| Kf5 | exf5 | 37,052 | 21,943 | 78 | 1.01 | 408,064 |

Each measurement includes standalone generation, completion and both verifier passes. Ranks 0 to 2 handled the first three jobs and ranks 0 to 3 handled the last four in a later round. They ran on shared GB10 machines. A secondary trial on Kg7 with 24.8 million slots, profile 16 and scale 4 on rank 3 failed to produce a plan in 12.28 s. No rates are inferred from the selected successes.

## Reproduction

Use the [parent setup](../#reproduce-on-linux). The audit checks the array and bitboard summaries and independently regenerates the list of legal replies. The seven move streams are numbered in table order. The [standalone replay](replay.time) took 56.46 seconds.

```bash
bash "$d/e4/replay.sh" "$t/tools" "$t/white" "$t/e4"
```

For discovery, set `WDL` to the local table directories and choose `i` from 0 to 6. Each `request` file gives the history, exit limit, slots, completion steps, profile and scale.

```bash
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1
read -r key pieces slots steps profile scale <"$d/e4/request$i"
bash "$p/run.sh" "$t/pilot" "$key" "$t/e4-$i" "$pieces" "$slots" "$steps" "$profile" "$scale"
```
