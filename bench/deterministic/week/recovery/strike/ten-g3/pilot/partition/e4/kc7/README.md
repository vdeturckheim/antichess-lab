# Eight White wins after 31.Kc7

After [28...Kg6 29.e4](../), Black can push **29...g4**. The continuation **30.Ne2 gxh3 31.Kc7** gives Black nine legal moves. White wins against all eight king moves. **31...h2** remains unresolved in this set. A Black pawn reaching h1 can promote to a king, so a strategy that covers just four promotions is insufficient.

Seven wins share one [proposal](plan.zst) and a reusable set of choices. The [multi-root worker](../../../../../../../alternatives/bc6/overlap/ne7/king/h5/kf6/hold/) keeps the choice map across inputs and clears the visited set for each root. It emits a complete, separate stream for each history. We used the first suggestion for conflicting moves. The [run](log) took [50.22 s](finish.time) to complete seven streams with a budget of 17 million steps per root. Its columns are row, completion flag, steps, cumulative map entries, visited states, choices, microseconds and history. The original checks took [15.21 s](verify.time) and [63.43 s](verifybits.time).

An [independent search](eighth.tsv) finished **31...Kg7** in [34.80 s](eighth.time), including both checks. The [eight verification rows](results.tsv) each report their own state count. Summing these counts overstates unique work when two strategies share positions.

## Replay

Use the [partition setup](../../#reproduce-on-linux). The script decompresses the eight decision streams, enumerates the legal replies and checks the full prefixes without consulting endgame files. The [20.00 s measurement](eight.time) used the [accelerated bitboard build](../../../../../../../bridge/forward/) and the unchanged array implementation.

```bash
b=$d/e4/kc7
bash "$b/replay.sh" "$t/tools" "$t/white" "$t/eight"
```

To reproduce discovery with a pilot build and local antichess WDL files, set WDL to the required colon-separated directories. Different table coverage can change choices. The archive replay remains the test of the published strategies.

```bash
h=$week/alternatives/bc6/overlap/ne7/king/h5/kf6/hold
bash "$h/build.sh" "$t/pilot" "$t/shared"
export PILOT_MERGE=first PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
read -r key pieces slots steps profile scale <"$b/eighth.tsv"
zstd -qdc "$b/plan.zst" >"$t/plan"
"$t/shared/forest" "${key%g6g7}" "$t/plan" 17000000 "$t/streams" <"$b/seven"
head -7 "$b/results.tsv" |cut -f1,2 >"$t/manifest"
"$t/white/verify" "$t/streams" <"$t/manifest" >"$t/checked"
"$t/white/verifybits" "$t/streams" <"$t/manifest" |cmp - "$t/checked"
export PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1
bash "$p/run.sh" "$t/pilot" "$key" "$t/kg7" "$pieces" "$slots" "$steps" "$profile" "$scale"
```
