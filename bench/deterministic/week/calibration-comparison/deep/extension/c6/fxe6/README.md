# White wins after 10.Qb3 Ne6 11.Qxe6 fxe6

**12.b5 wins against all 17 legal Black replies.** The [previous screen](../qb3/) checked 16. Against the last defense, 12...Rd8, White can play **13.f4 gxf4 14.h4**. One difficult branch runs 14...f3 15.exf3 Kf7 16.b6. Another runs 14...a5 15.bxa6 en passant. All captures, promotions and other continuations are replayed on the full opening history.

This closes **11...fxe6**. The other capture, 11...dxe6, remains open in this study. A proof against both would resolve 10...Ne6 after 10.Qb3. Black would still have 10...Nd5.

| Verified White win | Distinct states | White decisions | Longest continuation |
|---|---:|---:|---:|
| [12...Rd8](child.tsv) | 2,225,835 | 1,410,255 | 230 plies |
| [11...fxe6](parent.tsv) | 2,227,022 | 1,410,819 | 232 plies |

## Proof construction

A four-piece [pilot](../../../../../recovery/strike/ten-g3/pilot/) searched the hard child directly. It expanded 38,747,713 nodes and prescribed 27,445 decisions in the [provisional plan](plan.zst). Filling in the endings produced a [self-contained strategy](strategy.zst). Both independent checkers accepted it before composition. Combining that graph with the 16 [smaller proofs](../qb3/wins.zst) gave the parent strategy. Both checkers then replayed every reachable branch of the parent.

The [stages](times.tsv) took 77.71 seconds of summed wall time for the child including both checks and another 27.33 seconds for assembly and both parent checks. These figures exclude exploration, compilation, compression, retesting and the earlier 16 proofs. Peak RSS was 1,752,000 KiB on a shared GB10 CPU. The [planner](planner.tsv) and [completion](finish.tsv) logs give the raw counters.

## Reproduce offline

From the checkout root on Linux, run the following with the usual week dependencies. No GPU or table files are needed. The test also requires the previous proofs alone to leave the exact 12...Rd8 history uncovered. The rebuilt parent move stream is written to `$t/test/parent/1.dag`.

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/c6/fxe6
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/white" "$t/bin" "$t/test"
```

To regenerate the child separately, set `WDL` to the colon-separated absolute directories containing antichess WDL and DTZ tables. Local coverage and table versions may affect the plan. The tables are excluded from this package.

```bash
p=$week/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/full"
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_MERGE=first PILOT_DEFER_MISSING=1
export WDL_PIECES=5 PILOT_PRUNE=5
key=$(cut -f1 "$d/child.tsv")
bash "$p/run.sh" "$t/full" "$key" "$t/fresh" 4 53400000 19300000 14 4
cmp "$t/fresh/verified/sign" "$d/child.tsv"
zstd -dc "$d/plan.zst" |cmp - "$t/fresh/plan"
zstd -dc "$d/strategy.zst" |cmp - "$t/fresh/verified/1.dag"
```
