# Where 13...e5 still resists proof

After [13.Bh3](../), all Black replies except **13...e5** have verified White wins in the [previous experiment](../ne7/). In the remaining line, antichess forces **14.Bxc8 Rxc8**. Of White's 21 moves, **only 15.e3** remains outside the Black wins. That is the next position to solve.

**Update.** [15...g5 loses to 16.h4](g5/), bringing the total White wins after 15.e3 to **8 of 23**. The table below counts the earlier sample. The additional certificate has its own full-history replay.

The [101 trees](proofs.zst) cover 120,212 nodes when expanded. Each has its full move history from 1.c4. Each row below assumes the path above it in the same line. The counts describe legal choices at individual positions. They cannot be multiplied or added to estimate time remaining.

| Position after 14...Rxc8 | Side with certificates | Replies covered | Focus |
|---|---|---:|---|
| Before move 15 | Black | 20/21 | 15.e3 |
| 15.e3 | White | 7/23 | Study alternative Black defenses |
| 15.e3 Ne7 | Black | 17/21 | 16.Kc2, Kc3, Kd3, Ne2 |
| 15.e3 Ka5 | Black | 20/21 | 16.Kc3 |
| 15.e3 Ka5 16.Kc3 Ne7 | Black | 18/25 | Seven open White moves |
| 15.e3 Ka5 16.Kc3 Kb4 | Black | 1/2 | 17.Kxb4 |
| 15.e3 Ka5 16.Kc3 Kb4 17.Kxb4 Rd8 | Black | 18/24 | Six open White moves |

The seven losing Black replies in this set are 15...Kc5, Rd8, Rf8, e4, Nf6, h5 and h6. In the 16...Kb4 line the king can be taken two ways. **17.axb4 e4** gives Black a 17-node win. Taking with the king instead changes both the available captures and the work remaining.

## What the hardware returned

Seven [CUDA batches](runs/) across four GB10s produced **749 checked verdicts for 1,332 requests**, including 608 Black and 141 White wins. Each batch includes the input histories, slot budget, timings for each worker, coverage and returned certificates. Repeated positions and adverse outcomes count as requests. A later pair of searches of children returned 412 verdicts in 518 requests. That still left 16.Kc3 open after 15...Ka5. The objective for the next pass is to close the last required reply at one of these parents.

| CPU log | Trials | Slot budget in millions | Profile, scale, depth |
|---|---:|---:|---|
| kb | 1 | 118 | 16, 4, 5 |
| kw (White) | 1 | 96 | 14, 4, 5 |
| ab | 1 | 126 | 16, 0, 5 |
| zb | 1 | 143 | 16, 4, 6 |
| za | 13 | 72.3 | 16, 0, 6 |
| ax | 10 | 93 | 16, 4, 6 |
| zx | 17 | 78.4 | 14, 4, 5 |
| uy | 9 | 98.1 | 16, 0, 7 |
| m12, m14, m16 | 5 each | 9.6 | 12, 14 or 16 respectively, scale 0, depth 5 |
| mx | 7 | 49.1 | 14, 0, 6 |

The CPU trials searched for Black unless marked White. Each [log](runs/) has a tab-separated record with history, proof number, disproof number and reuse count, followed by a comma-separated record with history, expansions, slots, trees, gaps and seconds. Use the [same shared DFPN invocation](../ne7/) with the listed parameters. Exploratory searches include partial, repeated and unsuccessful runs on shared hardware. The workloads differ across CPU and CUDA.

## Verify

From a Linux checkout with the [week tools](../../../../build.sh) and Zstandard, run

```sh
p=bench/deterministic/week/recovery/strike/ten-g3/e5
bash "$p/replay.sh" "$PWD/build/cluster-bin" build/check-e5
```

Both independent move engines must agree with [the outcomes](sign.tsv). The replay checks all seven CUDA batches, regenerates both forced captures and the seven legal move sets, matches every proof to exactly one of them and checks the named single remaining candidates. No external proofs or tablebases are required.
