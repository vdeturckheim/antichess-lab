# One board left after 13...Kd7 14.b5

After [11...dxe6 12.f4 gxf4 13.h4 Kd7 14.b5](../dxe6/), the remaining defense is **14...f3**. White can play **15.exf3**. There are verified White wins at 19 of the 21 Black replies. The last two, **15...a5** and **15...a6**, force the same sequence **16.bxa6 Rxa6 17.Bxa6**. The first capture is en passant after 15...a5. The board and clock then agree. Any proposed continuation still requires verification under both original histories. The independent 13...f3 branch also remains open.

## Exchanging the move order

The existing proof against 14...Kc6 contains 15.bxc6 f3 16.exf3. Playing **14...f3 15.exf3 Kc6 16.bxc6** transposes. The [transfer script](swap.sh) changes the prefix of the 13 compact child proofs and the two large graph roots. The graph streams themselves remain unchanged. The join validates the projected histories and recomputes the strategy at 15...Kc6. Independent array and bitboard checks then replay it.

| White win after | Distinct states | Decisions | Longest continuation |
|---|---:|---:|---:|
| [15...Kc6](swap.tsv) | 3,635,912 | 2,312,090 | 202 plies |
| [15...Kc7](graph.tsv) | 137,401 | 69,848 | 112 plies |
| [15...Re8](graph.tsv) | 2,913,699 | 1,880,148 | 202 plies |

Against 15...Kc7, White starts with 16.Kd3. Against 15...Re8, White starts with 16.b6 axb6 17.Kd3. The Re8 proposal exceeded 9.4 million completion steps on the first attempt. The second attempt completed in 15,958,571 steps. [Timings](times.tsv) include both checkers on each successful graph. The [12 compact searches](search.tsv) expanded 51,659,443 nodes in 14.48 seconds of summed wall time, with peak RSS 542,720 KiB. This excludes exploratory work, the graph runs, builds and verification. The runs used a shared GB10 CPU.

## Reproduction

From a Linux checkout, rebuild the [earlier compact witnesses](../dxe6/), check the new trees and graphs, and verify that the [two open replies](open) leave the same board after forced moves. Neither a GPU nor any tables are needed for these commands.

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/c6/dxe6last
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/../dxe6/replay.sh" "$t/white" "$t/bin" "$t/compact"
bash "$d/replay.sh" "$t/white" "$t/bin" "$t/compact" "$t/replay"
bash "$d/search.sh" "$t/bin" "$t/cold"
```

The optional [regeneration script](regenerate.sh) uses the local WDL and DTZ table setup of the [previous experiment](../dxe6/). The [planner inputs](pilots.tsv) are recorded. The resulting plans may vary with local table coverage.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/full"
bash "$d/regenerate.sh" "$t/full" "$t/graphs"
```
