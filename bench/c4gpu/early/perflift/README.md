# Faster proof replay and frontier reconstruction

`lift-fast.cpp` is an experimental CPU alternative to [lift.cpp](../lift.cpp).
It reads the same inputs and emits the same status, frontier and JSON files.
The worker scripts in the repository still use the reference build unless
explicitly replaced.

## What changed

- After registration, exact FEN and path lookups use compact open addressing.
  Full keys decide every match, including en passant and both FEN counters.
  Vertices own their canonical text. Extra paths to one vertex retain their
  original spelling. Only the final status list is sorted by path.
- Expansion builds the eight parent ranks once. Each child rewrites the source
  and destination ranks. En passant also removes a pawn on the source rank.
  All moves still come from `legal`, and `play` applies them.
- Groups of up to 16 lookups prefetch independent hash slots before probing.
  The ordered edge list stores moves and pointers. Missing children share a
  contiguous FEN buffer per vertex. Traversal reuses its current path and
  streams buffered TSV fields.
- The original [journal](../journal.hpp), [memo](../memo.hpp) and
  [standalone replay checker](../../../../tests/replay.cpp) are unchanged.
  A cold run replays every direct proof. Warm runs require the existing digest
  match. Every new join is replayed before writing, with the same cost limit,
  draw check and repetition rejection. Scheduling metadata cannot close a node.

## Frozen worker measurements

One busy GB10 worker, GCC 13.3, one pinned core at nice 15,
`OMP_THREAD_LIMIT=1`. The same seed, all.tsv and packed journal were copied to
a private directory. Each build started with an empty memo. Two warm rounds
used candidate, reference, reference, candidate order. Every run after the
first was compared against the opposite build. All files matched byte for
byte excluding the build-specific memo.

| Measure | Reference | Candidate |
|---|---:|---:|
| Cold wall seconds, one run | 36.93 | 21.16 |
| Warm wall seconds, four runs summed | 63.06 | 31.27 |
| Warm CPU seconds, four runs summed | 62.80 | 30.99 |
| Warm peak RSS KiB, including mapped journal | 5,382,720 | 4,965,696 |

The warm refresh speedup was **2.02×** by the ratio of totals. This measures one CPU stage. The production build can expand on
four threads, and GPU batches run alongside it. These timings cannot predict
overall proof throughput or time to solve 1.c4.

The snapshot contained 1,086,165 paths, 580,775 direct certificates, 1,294
joins and 487,757 active vertices. The separate replay executable checked
every materialized join and its outcome. The [measured times](paired.csv)
and [input and output hashes](frozen.sha256) identify this run.
The multi-gigabyte worker files and memos stay private.

## Reproduction on a Linux worker

Run from the repository root with libcrypto.so.3, GNU time, GCC and OpenMP.
Select one spare core. The comparison expects a frozen directory with
`seed`, `all.tsv` and `trees/certificates.tsv`. Loose proofs are excluded.
Allow room for a full private copy and two output directories. The synthetic
tests run without a worker snapshot.

```bash
p=bench/c4gpu/early/perflift
export OMP_THREAD_LIMIT=1
nice -n 15 taskset -c "$core" bash "$p/test.sh"
ASAN_OPTIONS=detect_leaks=0 SANITIZE=1 nice -n 15 taskset -c "$core" bash "$p/test.sh"
nice -n 15 taskset -c "$core" bash "$p/compare.sh" "$snapshot" 2 > /tmp/lift.csv
```

The tests compare 16,011 synthetic paths including aliases, 174,679 serialized
children, both en passant directions, all five promotion choices, non-royal
kings and distinct counters. They also test mandatory captures, multi-level
joins, equal-cost choices, incomplete losses, damaged proofs, torn journal
tails, cache reuse, repetition and the 99-ply draw safeguard. Malformed path
tests intentionally trigger the reference program's uncaught exception.

For an isolated candidate build on ARM64, run

```bash
g++ -std=c++20 -O3 -mcpu=native -fopenmp -I. -I"$p/.." \
    -DLIFT_MAPPED -DLIFT_MEMO "$p/lift-fast.cpp" -l:libcrypto.so.3 -o /tmp/lift-fast
```

The executable writes to its proof directory, including packing and deleting
loose JSON files after verification. Always use a private copy for benchmarks.
The optional `monitor.sh` runs bounded one-core comparisons on new snapshots.
Pass a worker directory, a private output directory outside it, an absolute
stop epoch, an optional first sample epoch and optional interval in seconds.
It skips moving inputs and low-headroom samples, stops on stale progress or a
comparison failure, and records timeouts separately. Create `stop` in the
private output directory to prevent the next sample.

## Lookup grouping experiment

[`tune.sh`](tune.sh) times the expansion loop at five prefetch group sizes.
It changes a temporary source copy, adds a timer and checks each alternative
against the 16-lookup output. Two ascending and descending sweeps on the same
snapshot gave the following medians over four warm runs. See [raw data](windows.csv).

| Lookups per group | Median expansion seconds |
|---:|---:|
| 1 | 2.827 |
| 4 | 1.599 |
| 8 | 1.422 |
| 16 | 1.363 |
| 32 | 1.318 |

Grouped probes nearly halved the median expansion cost. Increasing the group
from 16 to 32 saved 45 ms at this stage, with no consistent improvement in total
wall time. The candidate keeps 16. The worker was shared and several timings
show CPU contention. Reproduce with
`nice -n 15 taskset -c "$core" bash "$p/tune.sh" "$snapshot" 2 > /tmp/windows.csv`.
Allow room for five output directories in addition to the input copy.

## Resident graph

The [optional resident experiment](RESIDENT.md) reuses the graph across
requests while checking an append-only prefix and re-evaluating all proof
state. Against the optimized one-shot executable it reduced six warm updates
by about 35% on each of two snapshot pairs. It held up to 2,360,576 KiB
between requests and needs a separate process lifecycle.

## Long-running regression checks

[`rolling.sh`](rolling.sh) rotates through rank, auxiliary selection and lift.
A default 30-minute interval means one check of each stage every 90 minutes.
This Linux sampler uses the sibling perflab and perfspare monitors. Set
`PERFLAB` and `PERFSPARE` if those scripts are installed elsewhere.
Use a dedicated new private output directory outside the worker.

```bash
nice -n 15 taskset -c "$core" ionice -c 3 bash "$p/rolling.sh" \
    "$worker" "$private_out" "$epoch_deadline"
```

Each sample takes and checks fresh copies, then deletes its own temporary
directory. A lock prevents duplicate watchers on the same output. A later
run can reclaim marked orphan snapshots. Only the last 16 timing files per
stage, a short status history and failure diagnostics remain. Inputs that
move during copying are skipped. A stale worker can resume at a later slot.
Place `stop` in the output directory to stop sampling.

Checks run one at a time, under process address-space and time limits. They
skip when available memory is below 68,000,000 KiB, free disk is below
180,000,000 KiB or one-minute load reaches 18. A five-second pressure check
stops a running sample below 45,000,000 KiB available memory or 125,000,000
KiB free disk. These margins are intended for the tested 20-core GB10.

## Checks on later snapshots

The one-shot comparison was repeated on three growing snapshots with one
warm round each. Two additional captures changed during copying and were
discarded before running the solver. Fresh captures were used for both
retries. Every accepted comparison matched, and the standalone executable
checked 4,338 current joins across the three runs, including repeats.

| Paths | Joins | Reference warm seconds | Candidate warm seconds |
|---:|---:|---:|---:|
| 1,136,565 | 1,344 | 34.78 | 16.21 |
| 1,234,965 | 1,488 | 35.31 | 19.71 |
| 1,251,765 | 1,506 | 39.76 | 17.81 |

Summing the paired warm timings gives **109.85 → 53.73 s** (2.04×). CPU
seconds fell from 109.47 to 53.13. Cold performance varied more. On the last
snapshot the cold runs took 34.91 and 33.71 seconds. See the
[raw runs](followup.csv) and [snapshot hashes](followup.sha256).

## Four-worker comparison with production settings

Each GB10 made its own stable copy of the local journal, task list and seed
while the main campaign continued. The workers ran the deployed mapped build
with a copy of its existing memo, followed by the new executable with an empty
memo, then warm runs of the new and deployed executables. The initial deployed
run could have a few cache misses. We compare only the last two runs, which
use fully warm proof memos. Each executable may use four threads for expansion.
The measurements include output writes. They exclude copying, compilation and
directory comparisons. Run order was fixed and concurrent workloads differed.

To run from the repository root with a trusted worker directory and an unused
scratch path on a Linux GB10, use

```bash
bash bench/c4gpu/early/perflift/rollout.sh "$worker" "$scratch"
```

The [harness](rollout.sh) leaves the copied inputs and outputs in the private
scratch directory for inspection. It never modifies the live worker. Reserve
space for the journal and two full sets of outputs. Only the packed journal
is copied. Pending loose certificates are excluded. Each directory comparison
includes all status rows, the ordered todo and child lists, and every joined
proof. The disposable memo is excluded.

| Worker | Registered paths | Replayed joins | Warm deployed seconds | Warm candidate seconds |
|---|---:|---:|---:|---:|
| A | 2,474,945 | 5,407 | 33.91 | 23.51 |
| B | 2,249,260 | 3,780 | 26.59 | 17.05 |
| C | 2,191,849 | 5,062 | 31.40 | 24.64 |
| D | 2,353,365 | 4,423 | 24.50 | 15.14 |

All comparisons matched across 9,269,419 registered paths and 18,672 joined
proofs counted by worker. The warm refreshes took **31.0% less elapsed time**
in aggregate (116.40 to 80.34 summed worker-seconds). The
[16 raw measurements](rollout.csv) include the cold candidate runs, which
took 58–110 seconds each. The previous executable started with its memo.
Do not compare those initial runs as a cold speed test.

The one-shot binary was selected for the live rollout. On each worker we
retained the previous reader and seeded the new one with its own local memo
from the successful comparison at the next refresh boundary. Every memo hit
still requires the digest check. A cache miss requires replay. The
[resident prototype](RESIDENT.md) remains experimental. The warm speedup
covers a refresh, not a full search wave or a completed strategy.

See [incremental joins and concurrent scheduling](INCREMENTAL.md) for the four-worker rollout and live measurements.
