# The 11...dxe6 defense and the last Kd7 reply

After **10.Qb3 Ne6 11.Qxe6**, [11...fxe6 loses](../fxe6/). Here Black plays **11...dxe6** instead. The White candidate is **12.f4 gxf4 13.h4**. The g-pawn capture on move 12 is forced. Against 15 of 17 Black replies to 13.h4, White has a verified win. The two remaining defenses are **13...Kd7** and **13...f3**.

| Candidate | Verified White wins | Remaining Black moves |
|---|---:|---|
| 13...Kd7 14.b5 | 21 of 22 | 14...f3 |
| 13...f3 14.exf3 | 13 of 16 | 14...Rc8, 14...Bh6, 14...Nf6 |
| 13...f3 14.exf3 Nf6 15.Nh3 | 18 of 19 | 15...Ne4 |

These counts apply only to the supplied strategies and full histories. No conclusion follows about the unresolved moves.

## White wins against 14...Kc6

White must play **15.bxc6**. The compact proofs cover 15 of the 16 legal replies. After **15...f3 16.exf3**, they cover 13 of 15. Two more [graph proofs](kc6.tsv) cover 16...Re8 and 16...Nf6. In each, White can play **17.Bd3**.

The [combined proof](kc6-parent.tsv) at 14...Kc6 has **3,637,446 distinct states**, **2,312,775 White decisions** and a longest continuation of **204 plies**. On a shared GB10 CPU, graph assembly took 15.41 s and the array and bitboard replays of that parent took 4.53 s and 22.90 s. The second child strategy exceeded an initial 4.2-million-step completion budget. It completed in 11,679,316 steps on the retry.

## Reproduce offline

From the checkout root on Linux, use the same [week tools](../fxe6/) and both White checkers. The first replay validates the compact proofs and three small graph proofs before unfolding the latter into the compact collection. The [compact counts](counts) and [missing histories](open) describe that stage. The second replay joins the two large graph proofs and checks 14...Kc6. Removing them must expose exactly two missing histories.

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/c6/dxe6
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/white" "$t/bin" "$t/compact"
bash "$d/kc6.sh" "$t/white" "$t/compact" "$t/kc6"
cmp "$d/kc6-parent.tsv" "$t/kc6/parent.verify.tsv"
```

The [19 cold searches](search.tsv) used shared DFPN, scale 4, with table probing disabled. They expanded 98,646,878 nodes in 28.81 seconds of summed wall time. The largest peak RSS was 622,080 KiB. A fresh run compared the counters and exact JSON output. Rebuild these independently with

```bash
bash "$d/search.sh" "$t/bin" "$t/cold"
```

The five [graph searches](pilots.tsv) used four-piece provisional exits with pruning through five pieces. The [stage log](times.tsv) gives wall seconds and peak RSS in KiB for the successful runs. Times below 0.01 s can appear as zero. Measurements exclude exploratory searches, failed runs, builds and packaging. To regenerate the streams, use the [pilot dependencies](../../../../../recovery/strike/ten-g3/pilot/) and set `WDL` to the colon-separated local table directories. Table contents affect the resulting proposals. The packaged proofs can be verified without those files.

```bash
p=$week/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/full"
bash "$d/regenerate.sh" "$t/full" "$t/graphs"
```
