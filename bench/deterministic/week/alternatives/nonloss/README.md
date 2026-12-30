# Can Black rule out a forced White win more cheaply?

A forced win after **1.c4** needs to work against every Black reply. A single defense that guarantees Black at least a draw would disprove a forced White win. To prove 1.c4 loses, Black must force a win. A non-loss strategy alone leaves the difference between a draw and a Black win unsettled.

The baseline [1...Nc6 tally](../) has 15 verified Black wins from 22 White replies. We tried a direct search for Black non-loss on the other seven. Each worker ran two CPU jobs in sequence, including one control across the four machines, alongside the existing Linux GB10 workload. The opening inputs used no prior plan. The pilot allowed six-piece non-loss hints, 29.5 million slots, profile 14 and scale 5. Only a full policy accepted by both checkers would count.

**No additional White second move was covered.** The seven searches exhausted all 29.5 million slots apiece without extracting a plan. The 198,157,915 total expansions took 125.23 summed seconds in the seed stage. The [2.a3 control](../a3/) already has a verified Black win. Here it yielded a candidate, but [completion failed](control.log). This shows the same test can fail on a known win. No draw, refutation of 1...Nc6 or solution-time estimate follows.

[Rank 0](0.tsv), [rank 1](1.tsv), [rank 2](2.tsv) and [rank 3](3.tsv) list rank, full history, return code, proof and disproof estimates, expansions, used slots, reuses, probes, known hints, seed seconds and peak KiB. Status 2 means no usable plan. Status 3 means the proposal did not complete.

## Reproduce

With the [week binaries](../../) on Linux, check all 683,351 baseline proof nodes, recompute the unresolved histories from the legal moves and check the measurement totals.

```bash
d=bench/deterministic/week/alternatives/nonloss
bash "$d/check.sh" "$week_bin"
```

For another search use the [pilot and policy builds](../../recovery/strike/ten-g3/pilot/) with `PILOT_CACHE=1`, GNU time and absolute local table directories in `WDL`. Run once per rank, 0 through 3, in a fresh directory. Inventory and timing can differ. The check script validates the archived scope and totals independently of a search rerun.

```bash
bash "$d/trial.sh" "$pilot_bin" "$policy_bin" "$rank" "$t/trial-$rank"
```
