# White wins after 10.Ke3 Nd5 11.Qxd5 f6

**12.Qxg8 Rxg8 13.Kd2** wins against every Black reply. The [compact run](../replies/) covered 17 of the 20 replies. This separate [graph proof](strategy.zst) covers all 20, including 13...Rh8, 13...d5 and 13...d6. It raises the verified White wins after 11.Qxd5 to **12 of 18**. The remaining Black replies are 11...d6, ...Rc8, ...Rd8, ...Bh6, ...Nh6 and ...Nf6.

The first proposal, with five-piece table exits, stopped at guide line 118. A four-piece cutoff let the search find a strategy with 39,152,295 expansions and 34,673 planned White decisions. Filling out the table endings required 8,488,209 steps. Both independent verifiers accepted 2,452,282 distinct states, 1,541,222 White decisions and a longest continuation of 194 plies, starting with the [whole opening history](manifest). The proposal by itself carries no proof weight.

The four [stages](times.tsv) took **76.30 seconds** summed wall time on a shared GB10 CPU, including 2.59 seconds of array verification and 13.32 seconds of bitboard verification. Peak RSS was 1,772,608 KiB. These are measured times for one successful run with local tables, excluding the first proposal, compilation and packaging. [Planner](planner.tsv) and [completion](finish.tsv) logs are included.

## Offline replay

From the repository root, generate the two White graph checkers. No tables or GPU are needed. Both checkers must accept the strategy and reject a truncated file.

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/c6/share/f6
t=$(mktemp -d)
mkdir "$t/checkers"
bash "$week/shortcut/build.sh" "$t/checkers/jobs"
bash "$week/recovery/pawn/nh4/build.sh" "$t/checkers" "$t/checkers/white"
bash "$d/replay.sh" "$t/checkers/white" "$t/check"
```

## Regeneration

Use the [pilot](../../../../../../recovery/strike/ten-g3/pilot/) with local antichess WDL and DTZ tables. Coverage and file versions can affect the generated proposal. No third-party tables are bundled. The recorded [plan](plan.zst) is included for comparison.

```bash
p=$week/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/full"
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_MERGE=first PILOT_DEFER_MISSING=1
export WDL_PIECES=5 PILOT_PRUNE=5
key=$(cut -f1 "$d/manifest")
bash "$p/run.sh" "$t/full" "$key" "$t/fresh" 4 46900000 8700000 14 4
cmp "$t/fresh/verified/sign" "$d/sign.tsv"
zstd -dc "$d/plan.zst" |cmp - "$t/fresh/plan"
zstd -dc "$d/strategy.zst" |cmp - "$t/fresh/verified/1.dag"
```
