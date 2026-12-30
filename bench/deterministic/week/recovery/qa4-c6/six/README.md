# Five-piece proposals below 15...f4

The six [positions](keys) are a snapshot after the [10...f5 strategy](../../qa4-king/). They were assigned once each to four Linux GB10 workers by zero-based row modulo four. The initial pilot proposed a strategy for Black on all six and none for White. All six first completions failed. No win follows from these proposals.

The CPU split subsequently closed row 6, **18.Rxh4**, with 31,015 verified nodes. A [four-piece run](../../qa4-king/endings/) closed four other positions directly. The last one required [splitting the replies](../../qa4-king/endings/split/) and checking the combined strategy. The cutoff counts the pieces remaining on both sides combined.

Each rank directory contains one compressed proposal per target, its pilot log, the failed completion diagnostic and the time in seconds and peak KiB of the attempted completion. Trailing spaces in diagnostic lines are stripped. The results files contain rank, row number, target side, exit code, proof and disproof numbers, expansions, used slots, reuses, table probes and known outcomes. Code 2 means the pilot returned no plan. Code 3 records a plan without successful completion.

To repeat, use [the pilot build](../../strike/ten-g3/pilot/) with absolute table directories in `WDL`. The machines used different local sets, so proof counts and timings may vary. The four-piece retry skips the already verified row 6. Each invocation needs a fresh destination.

```bash
p=bench/deterministic/week/recovery/qa4-c6/six
bash "$p/run.sh" "$pilot_bin" "$t/first-$rank" "$rank"
CUT=4 bash "$p/run.sh" "$pilot_bin" "$t/retry-$rank" "$rank"
```
