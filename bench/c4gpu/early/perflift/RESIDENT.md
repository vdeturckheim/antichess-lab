# Reuse the graph across refreshes

The [resident experiment](resident.patch) applies only to a private build
of [lift-fast.cpp](lift-fast.cpp). Its process keeps the path and FEN indexes,
expanded moves and child buffers between requests. It measures how much CPU
work can be saved when successive scout and focus batches update a common
graph.

## Results

Each comparison used one pinned CPU core at nice 15 on a busy GB10 worker.
The baseline is a fresh process running the optimized one-shot build on every
update. Both builds use their own persistent direct-proof memo. The table sums
six updates after the initial cold run and excludes independent rechecking
outside the timed code.

| Snapshot pair | Graph size, paths | Wall seconds, one-shot → resident | CPU seconds | Resident idle peak KiB |
|---|---:|---:|---:|---:|
| [Adjacent waves](adjacent.csv) | 1,191,765 → 1,194,165 | 52.49 → 34.05 | 51.59 → 33.73 | 2,244,416 |
| [Larger jump](growth.csv) | 1,086,165 → 1,172,565 | 53.38 → 34.59 | 52.70 → 34.13 | 2,360,576 |

Elapsed time fell by about **35%** in both comparisons. The extra idle memory
is material on a machine where GPU and CPU share RAM. Maximum RSS during
processing, including journal mappings, went from 5,502,592 to 5,581,952 KiB
for adjacent waves and from 5,384,960 to 5,629,760 KiB for the larger jump.

Each pair is a controlled stress test. It deliberately rolls the journal back
and restores it. The graph never shrinks. The method that runs first
alternates each turn. Fresh processes use GNU time. The resident process
measures request handling with a monotonic clock and process CPU time,
including clearing prior results and releasing the journal. This excludes its
initial executable launch, final process teardown, idle wait and client I/O.
Resident maximum RSS is the process high-water mark through that request.
Idle RSS comes from Linux /proc after each reply.

Files matched byte for byte at every turn, excluding the build-specific memo.
The standalone verifier replayed 10,105 current joins in the adjacent trial
and 9,403 in the larger trial. These totals count repeats across seven turns.
They do not count distinct discoveries or establish a result for 1.c4.
[Adjacent hashes](adjacent.sha256) and [growth hashes](growth.sha256) identify
the private inputs.

## What can persist

1. Reread the graph before every request. Check every historical path and
   complete FEN in the same row order, including aliases and duplicate rows.
   Reject a rewritten or truncated prefix. Append new positions and merge only
   the new sorted ranges into path order and reverse depth order.
2. Check unresolved edges against an exact index of newly registered FENs.
   An edge can now lead to a known vertex. Keep original missing-child byte
   lengths so later edges still refer to the correct FEN.
3. Clear proof paths, signs, costs, open counts and visit flags. Reopen and
   index the current journal. Process every direct proof with the existing
   memo and checker. A previously direct position whose proof disappears may
   need its first expansion.
4. Rebuild joins from the current children and independently replay each
   proposed join. The current status table identifies live joins. Old JSON
   files alone cannot establish a result.
5. Flush all outputs, close the journal and unmap it before acknowledging
   the request. Keep the graph in process memory only.

## Reproduce

Run on Linux from the repository root with the same dependencies as
[the one-shot benchmark](README.md), plus Bash and GNU patch.

```bash
p=bench/c4gpu/early/perflift
export OMP_THREAD_LIMIT=1
nice -n 15 taskset -c "$core" bash "$p/resident.sh"
ASAN_OPTIONS=detect_leaks=0 SANITIZE=1 nice -n 15 taskset -c "$core" bash "$p/resident.sh"
nice -n 15 taskset -c "$core" bash "$p/resident.sh" "$earlier" "$later" > /tmp/resident.csv
```

No arguments runs a synthetic test of edge repairs, duplicate records,
aliases, journal rollback, changed-prefix rejection and a corrupted proof.
With two snapshots the script requires matching seed files, an append-only
all.tsv and a packed trees/certificates.tsv in each directory. It builds
private copies, creates a partial graph with up to 2,400 extra rows and runs
the following sequence. A and B denote the earlier and later journals.

| Turn | Graph | Journal |
|---|---|---|
| 1 | Earlier | A |
| 2 | Earlier | B |
| 3 | Partial | B |
| 4 | Partial | A |
| 5 | Later | B |
| 6 | Later | A |
| 7 | Later | B |

## Operational limits

This prototype has a different command protocol. Its arguments are output
directory, seed and graph path. Send one proof directory per input line.
Wait for a successful response before consuming outputs or changing inputs.
Allow only one writer. A failed request invalidates the session. Discard
incomplete output and restart from a consistent snapshot.

No live search script uses the session. A production integration would need
an explicit memory ceiling, restart and fallback behavior and measurements of
GPU overlap. Once the GPU batch takes longer than the CPU refresh, additional
CPU savings may only free resources.

## Repeated graph updates

[`soak.sh`](soak.sh) compares the resident build with the original lift on
a deterministic graph that starts with 1,800 synthetic roots. It appends
generated children in groups of 256 and then repeats ten unchanged requests.
All 89 comparisons matched, ending with 21,720 paths and 21,716 active
vertices. The idle memory reading remained at 55,936 KiB for the final ten
requests. See [all observations](soak.csv). Linux reports approximate
resident counts through /proc, which can differ from the process usage API.

The soak uses an empty journal to isolate edge repair and traversal. Its
memory result covers this short synthetic sequence only. A day-long live
worker with a growing journal would need separate memory monitoring.
Reproduce with `nice -n 15 taskset -c "$core" bash "$p/soak.sh" > /tmp/soak.csv`.

## Optional live snapshot checks

[`capture-pair.sh`](capture-pair.sh) is a private-snapshot helper for the
[bounded monitor](rolling.sh). It takes a copy, waits up to 150 seconds for
both the graph and journal to grow, checks the new prefix and runs the same
seven-turn comparison. Each capture verifies inode, size and modification
time before and after copying. Unstable copies get one retry. The sample
skips if no stable pair is available.

Use a separate new private output directory and offset the first sample
from other checks on the same core. The following configuration allows one
attempt every six hours. Each sample has an 870-second limit and the same
low-memory and low-disk guards as the one-shot monitor.

```bash
RESIDENT_ONLY=1 nice -n 15 taskset -c "$core" ionice -c 3 \
    bash "$p/rolling.sh" "$worker" "$resident_out" "$epoch_deadline" "$first_sample" 21600
```

The worker is read-only. Both copies, intermediate binaries and all output
proofs are removed after each comparison. The monitor retains a compact
summary and recent timing CSVs. An idle sample slot does no solver work.
