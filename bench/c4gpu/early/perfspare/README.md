# Spare GPU batch scheduling for 1.c4

The C++ candidate in this directory performs two independent CPU tasks from
[overlap.sh](../overlap.sh). It leaves proof search and certificate replay unchanged.
The [production wrapper](../overlap.sh) supports the optional spare.fast executable for both operations and falls back to the original commands. See [deployment measurements](../perflab/README.md#four-worker-deployment).

## Measurement

One frozen worker snapshot contained 377,039 candidate rows, 817,365 status rows,
927,180 estimates and 86,400 tried paths. Each stage ran in both orders twice
at each of 64, 128, 192, 384 and 576 requested tasks. All 40 output comparisons
matched byte for byte, including order. Each row summarizes 20 pairs from
[paired.csv](paired.csv). Wall time and CPU seconds are totals. RSS is the
maximum per process reported by GNU time.

| Stage | Wall s, original → candidate | Speedup | CPU s | Peak RSS KiB |
|---|---:|---:|---:|---:|
| [spare.cpp](../spare.cpp) selection | 17.12 → 5.44 | 3.15× | 17.00 → 5.27 | 130304 → 74752 |
| AWK open-path filter | 3.96 → 0.40 | 9.90× | 3.83 → 0.40 | 2560 → 6144 |

These are warm-file measurements on a busy GB10 worker, pinned to one core
at nice 15 with GCC 13.3.0. GNU time rounds to 0.01 s, significant for the short
filter runs. Selection saved about 584 ms per batch, some or all of which can
overlap replay. The serial filter saved about 178 ms. End-to-end proof speed
and time to verified closure remain unmeasured for this change.

The timing snapshot holds status fixed. To test stale work, we also passed
16 historical task lists and one new 576-row list through both filters against
a later 834,165-row status file. Of 5,632 inputs, both filters returned the same
5,279 rows in the same order, including 550 of the new 576.
See [changed.csv](changed.csv) and [input fingerprints](inputs.sha256).
Raw worker snapshots stay off-repository. The synthetic suite runs without them.

## Behavior

Use immutable regular files for todo, status and estimates. Never truncate a
mapped file while the program is reading it. Tried paths use a stream and can
be empty via `/dev/null`. Run selection with the same arguments as `spare`.
It keeps the first todo FEN per path, preserves exclusions across later estimates
and takes the last eligible estimate. A size-limited heap sorts by the original
score and then by path. ARM CRC instructions help index the data. Full path and
FEN comparisons decide equality.

The optional `--open tasks latest.tsv` command accepts two-column tasks
and the canonical seven-column lift TSV with literal zero for unresolved status.
It keeps the last task FEN per path and emits matching unresolved paths in
status order. Use the fresh post-replay status here. Neither filter validates
proofs. All imported work still requires independent replay.

## Reproduce on a Linux worker

Run from this directory with a free core selected. The default comparison builds
the reference from source. Set `REF_BINARY` to the frozen worker executable to
use the deployed build instead, as in the measurements above. The snapshot
directory needs todo.tsv, latest.tsv, estimates and tried.

```bash
bash test.sh
ASAN_OPTIONS=detect_leaks=0 SANITIZE=1 bash test.sh
nice -n 15 taskset -c "$core" bash compare.sh "$snapshot" 2 > /tmp/paired.csv
g++ -std=c++20 -O3 -mcpu=native -ffp-contract=off spare-fast.cpp -o /tmp/spare-fast
nice -n 15 taskset -c "$core" bash changed.sh /tmp/spare-fast "$later_status" "$history"/* > /tmp/changed.csv
```

The explicit build command targets AArch64. Omit `-mcpu=native` on x86.
The history directory should contain only two-column task lists. Both comparison
scripts stop on any output mismatch. The synthetic suite passed in release and
ASan/UBSan builds on the worker.

## How much selection time is visible?

In a [100-batch timing window](window.csv) on the same worker, main replay
averaged 7,792 ms, the parallel batch averaged 6,576 ms, and the tail after main
averaged 393 ms. Only two parallel batches ended after main. Assuming unchanged
GPU work, batch widths and main timing, reducing selection by 584 ms every time
would save just 11.68 ms per batch on the critical path. Compute this estimate as
the mean of `min(584, max(0, extra_ms - main_ms))`. Prioritize the serial filter
when measuring wall time. Faster selection may still free CPU resources.

An optional watcher reruns both orders on newly frozen snapshots.
Use `nice -n 15 taskset -c "$core" bash monitor.sh "$worker" "$private_out" "$epoch_deadline" 2100`.
It records per-stage times, flags slowdowns, stops on comparison failure or stale
progress and skips samples when files change during copying or resources run low.
The output directory must be outside the worker. Create `$private_out/stop` to
prevent another sample. Each sample uses the source reference by default.
