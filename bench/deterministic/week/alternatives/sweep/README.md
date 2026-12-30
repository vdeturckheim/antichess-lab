# How many parent positions did CUDA prove?

On the same [eight 1...Nc6 queues](../rotation/), one shallow pass over the whole frontier proved 1,800 parent positions for the requested color. The rotated 300-history pass proved 194. **No run settled its branch root.** These are replay counts across separate runs. They can include repeated positions and nested proofs.

| Dispatch | Histories | Checked outcomes | Requested color | Parents for either color | Parents for requested color | GPU service | Scout wall |
|---|---:|---:|---:|---:|---:|---:|---:|
| Original 300 | 2,400 | 164 | 34 | 41 | 41 | 5.785 s | 9.832 s |
| Rotated 300 | 2,400 | 463 | 331 | 194 | 194 | 5.006 s | 11.659 s |
| Full frontier at 96k | 30,117 | 5,444 | 5,333 | 1,800 | 1,800 | 1.901 s | — |
| Full frontier with retries | 30,117 | 5,902 | 5,760 | 2,114 | 2,104 | 12.332 s | 52.856 s |

[Raw rows](results.tsv) come from four shared GB10 workers. We summed service and wall counters across runs. The shallow row uses the first stage of the full pass, which did not time independent verification separately. The full run includes that stage. The full timings include wait time for other jobs, particularly worker 2, which spent 28.19 seconds on round 44. The scout wall counter ends after replaying the individual trees and excludes the separate parent composition. These figures cannot establish a speedup in time to verified opening proof.

## What counts

The independent [composer](fold.cpp) takes just the individually verified trees from one run. It reconstructs the legal moves of each ancestor up to that worker's branch root. A losing child proves a win. A loss requires a win at every legal child. A missing child stays unknown. Every resulting tree goes through both external checkers. The count excludes direct scout results. No CPU sibling trees, tables or pre-existing database outcomes are used in this comparison.

A requested win is a win for Black here, determined from the player to move after replaying the entire opening. The `covered` column counts each frozen gap once if a requested win occurs there or at a prefix. This can differ from the requested count because an alternative move may retire several candidate lines. Counts do not measure new database entries. The `root` column records a complete verdict for either color at the assigned subproblem.

## Reproduce

On Linux with the [week dependencies](../../), Bash, gzip and Zstandard, from the repository root

```bash
week=bench/deterministic/week
p=$week/alternatives/sweep
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$p/../rotation/compare.sh" "$t/bin" "$t/rotation"
bash "$p/compare.sh" "$t/bin" "$t/replay"
cmp "$p/results.tsv" "$t/replay/results.tsv"
```

The first comparison reconstructs the two 300-history selections. The second regenerates the wide inputs, compares them with the archived pools, matches first-stage scores against the proof records and replays all 24 dispatches and eight first-stage subsets. Timings come from the original logs.

For live experiments, use a running [CUDA service](../../gpu/) and a completed per-history search directory in `track`. Each input is a legal gap or an alternative from a CPU report. The scout groups identical full FENs but checks a candidate independently at every history. It uses negamax128 on round 44 and bands128 on round 46. Subsequent stages retry selected candidates at 640,000 and 4,100,000 slots.

```bash
bash "$p/run.sh" "$t/bin" "$owner" "$track" 44 "$t/run"
bash "$p/save.sh" "$t/run" "$t/archive"
```

## Background worker

The [worker](worker.sh) uses spare capacity for 96,000-slot requests outside the main dispatch. It samples completed rounds across supplied lanes, skips recent same-profile attempts and checked database hits, and caps each pass at 10,000 candidates. Live results differ from the historical experiment. The original search keeps its full CPU strategy and deeper GPU retries. The background process ingests replayed trees and independently recomposed parents through the checked book. A root found here must also pass the ordinary opening assembler.

```bash
bash "$p/build.sh" "$t/fold"
CYCLES=1 bash "$p/worker.sh" "$t/bin" "$t/fold" "$owner" "$t/backfill" "$end" "$lane"
```

Use a Unix deadline in `end`. Omit `CYCLES` for continued sampling. Use the same lane order on resume, with one working directory per worker. A `STOP` file there stops polling at a batch boundary. Progress fields are track index, wave, CPU timestamp, color, candidates, sent, verified, requested wins, parents, requested parents, covered gaps, branch verdict flag, start and end timestamps.
