# Choosing CUDA search modes during CPU replay

We tested modes for the auxiliary batches described in [overlap](OVERLAP.md). Each GB10 worker supplied four saved batches from its own 1.c4 subtree, with no repeated path keys within that worker. Trials 1, 3 and 4 used the first 192 positions per batch. Trial 2 used 256. Every search allocated three million nodes per position. We serialized the benchmarks with production GPU jobs, including startup, writing proofs and independent CPU replay in elapsed time. These isolated measurements exclude live task selection and import. Other CPU work could continue.

## Selection and follow-up

The three modes common to trials 1–3 gave the following results on 2,560 paths. Counts include only checked verdicts.

| Mode | Worker seconds | Verified | Mover losses |
|---|---:|---:|---:|
| bands128 | 38.795 | 246 | 1 |
| bands256 | 29.547 | 240 | 2 |
| counter256 | 27.249 | 294 | 1 |

Counter256 was especially productive on workers B and D. We chose it there and kept bands ordering with 256 threads on A and C, where it covered more paths than counter256. The choice is specific to these subtrees. The remaining exploratory modes appear in [the raw timings](auxiliary/timings.csv).

Trial 4 tested these choices against the prior bands128 mode on 768 other paths. We reversed the order across workers within each pair.

| Worker | Selected | Baseline / selected verified | Baseline / selected ms |
|---|---|---:|---:|
| A | bands256 | 17 / 16 | 3042 / 2266 |
| B | counter256 | 11 / 10 | 2834 / 2101 |
| C | bands256 | 44 / 42 | 3174 / 2268 |
| D | counter256 | 3 / 9 | 3329 / 2000 |

The selected modes produced 77 verified results in 8.635 worker-seconds against 75 in 12.379, **47.2% more verified results per worker-second**. Both groups found three losses for the side to move. They agreed on 64 common results. The aggregate count advantage came entirely from D. Three workers gave up some coverage for speed. One follow-up batch per worker cannot establish a general improvement in time to solve 1.c4.

Across all four trials we staged 115 certificates for paths that were still open and matched the live FEN. Subsequent live replay showed all 115 solved. These are local results and can include positions independently resolved by concurrent work.

## Live use

Write bands256 or counter256 followed by a newline to spare.mode in the worker directory. Remove that file to return to bands128. The [controller](overlap.sh) estimates the time to add another 192 positions using the last measured auxiliary time per chunk plus 250 ms. It still backs off after overruns.

| First live batch | Positions | CPU replay ms | Auxiliary ms | Tail ms | Imported |
|---|---:|---:|---:|---:|---:|
| A | 384 | 8666 | 5348 | 279 | 51 |
| B | 384 | 8883 | 5237 | 440 | 34 |
| C | 384 | 9674 | 5263 | 250 | 43 |
| D | 384 | 6981 | 4758 | 272 | 61 |

The tail includes waiting and import after main replay. These observations cannot isolate resource contention during replay.

## Reproduction

Follow the [GB10 build steps](LANES.md#reproduction) through the change into the build directory. From there run the following with a fresh directory per worker and trial.

```bash
set -euo pipefail
worker=A
trial=aux4
mkdir sample
gzip -dc "$p/auxiliary/$worker/$trial.tsv.gz" >sample/tasks
mapfile -t modes < <(awk -F, -v w="$worker" -v t="$trial" \
  '$1==w && $2==t {print $4"/"$3}' "$p/auxiliary/timings.csv")
bash "$p/bench-spare.sh" sample "${modes[@]}"
```

The [input archive](auxiliary/) includes signed verdicts by trial, budget-mode and path. The harness rejects disagreement among solved results. Unknowns remain unresolved. Run `bash bench/c4gpu/early/test-overlap.sh` from the repository root for the integration checks.
