# Frontier growth, GPU batching and exchange economics

This is a read-only diagnostic for the 1.c4 search. No worker policy or network
service was changed. The overlap fixtures, archive comparison and
pressure sampler ran on a single low-priority CPU core on worker D.

[Frozen parent recovery](CLOSURE.md) added 646 independently replayed
parent proofs, including 431 obtained by probing previously unregistered
children. The four seed outcomes remained unchanged.

## Does the frontier force smaller GPU batches?

Worker D at wave 629 had 1,506,165 paths, 811,678 checked direct entries,
2,033 joins and 672,277 active vertices. The packed journal occupied about
4.2 GiB, children.tsv 1.1 GiB, status.tsv 290 MiB and todo.tsv 76 MiB.
A spot check showed 97 GiB available, 351 MiB swap used, zero OOM kills
and memory PSI averages of zero across 10, 60 and 300 seconds. This snapshot
cannot rule out brief earlier pressure or attribute swap to a particular job.

All 100 latest successful auxiliary timing entries used the 576-root cap.
Main CPU replay averaged 15,214 ms, auxiliary work 6,359 ms and the remaining
tail 72 ms. Minimum measured replay time minus auxiliary work was 7,320 ms.
The first scout chunks in waves 624–628 were 570 rows each. First focus
chunks were 80, 204, 116, 52 and 80 rows, consistent with the widened schedule.
There was no visible batching reduction in this window. See the
[aggregate](window.csv). The live log changes, and the original 100 rows
were not archived.

One safe candidate for a controlled trial is to add a fourth **sequential**
192-root auxiliary chunk under the existing memory guard. This would raise
the total to 768 roots, retaining the 3 million node budget per root and
576 million nodes per individual launch. A linear projection gives 8,479 ms
per auxiliary run. This is an estimate, with no measurement of chunk four's
proof yield, GPU runtime, CPU interference or import cost. The installed
selectors and controller currently cap the total at 576. The selector limit,
wrapper and fallback would all need to agree before a trial.

The main competing change is [faster graph reconstruction](../perflift/).
It may consume the measured slack. Benchmark it first, then measure the new
tail before changing widths. Report additional independently replayed imports
per elapsed wave and back off on tail overruns. Do not multiply the projected
GPU gain and the isolated CPU speedup.

```bash
p=bench/c4gpu/early/perfpressure
tail -100 "$worker/spare-runs/timing" | awk -f "$p/timing.awk"
nice -n 15 taskset -c "$core" bash "$p/pressure.sh" "$worker" 600 > /tmp/pressure.csv
```

The sampler uses a one-second sleep, observes Linux process names in the
worker directory and records system-wide pressure deltas. Its stage labels
are approximate. RSS may include shared or mapped pages and is not an exact
measure of unified GPU allocation.

### Follow-up on a larger frontier

At wave 981, the [next 100-round sample](later-window.csv) still had 576 tasks
in all 100 auxiliary rounds. CPU replay averaged 24,543.65 ms, auxiliary work
6,841.81 ms and the tail 94.70 ms. Minimum slack was 13,633 ms before the
updated CPU build. These log windows include successful auxiliary jobs only.

The [240-second sample](pressure.csv) covered waves 981–984 with 237 samples.
System-wide available memory reached a sampled low of 66,220,224 KiB. This is
only 1,220,224 KiB above the 65,000,000 KiB threshold used to widen focus
batches. There were no observed swap or OOM increments. Memory pressure
reported 385 microseconds of full stall. The host was also running a CPU
comparison during part of this interval. Shorter dips can fall between samples.
Keep the existing widening thresholds and bound the number of simultaneous
launches.

## What would faster links buy?

The [frozen exchange experiment](../exchange/README.md) covered 981,738
targets. Pooling existing certificates recovered 573 extra direct paths
(0.0584%) and 18 additional joins. Most gains landed on A and C.

| Destination | Extra direct paths | Other possible sources excluding A↔C | Minimum unique A↔C contribution |
|---|---:|---:|---:|
| A | 353 | B ≤ 89, D = 0 | 264 |
| C | 187 | B ≤ 51, D = 0 | 136 |

At least 400 of the 573 extra direct paths (69.8%) required the A↔C pair in
that comparison. The pair's total source hit counts were 297 and 144, so its
additional direct contribution lies between 400 and 441. D gained two direct
matches among 274,962 targets. These are historical path-level bounds. They
do not estimate the current overlap of concurrent GPU jobs.

As a bandwidth model, sending one 16-byte routing identifier per target to
three other workers would move 47,123,424 bytes in aggregate. Serializing
that entire payload over a single link takes at least 37.7 ms at 10 Gb/s or
1.9 ms at the reported 200 Gb/s line rate. This leaves out round trips,
headers, destination metadata, exact identifiers, certificate payloads and
all software costs. Actual RDMA throughput and latency were not tested.
The source replay scans took 13.37–36.47 seconds. Reducing full scans by
indexing new certificates and their internal strategies appears more valuable
than optimizing the small request transfer first.

### Proposed first comparison

1. On A and C, measure same-wave overlap among selected scout, focus and
   auxiliary paths. Repeat on all four workers. Track overlap by node budget
   and mode, since complementary search modes may warrant duplicate work.
2. Maintain a local index of eligible source strategies as proofs arrive.
   Exchange compact batches of target identifiers and return only matching
   strategies. Keep large frontiers local. Use a connection-free offline
   control, then compare ordinary transport and RDMA only after measuring
   padding, response size, lookup time, independent replay time and useful hits.
3. A distributed transposition table can supply ordering hints. Matching board
   identities alone cannot discharge an obligation. Verify complete placement,
   side, en passant, destination clock and approach history. Replay every
   returned proof with the destination checker and every resulting join.
4. Measure elapsed time to newly verified parent results. A timeout, failed
   import or fingerprint collision is never a draw or a proof.

### Offline duplicate counter

[`overlap.cpp`](overlap.cpp) accepts four read-only two-column path/FEN files.
It stores full identities and counts one membership per worker and identity.
The shared count is the number of identities on at least two workers.
Redundant memberships sum the excess over one owner, an optimistic candidate
count for deduplication. Pairwise counts overlap and must not be summed.

The literal FEN row includes both counters. The clock row drops the fullmove
number, while the board row drops both counters and retains the side and en
passant square. The relaxed identities are candidate routes only. None of
these levels contains repetition histories. No transport is implemented.

```bash
bash "$p/test.sh"
g++ -std=c++20 -O3 -I. "$p/overlap.cpp" -o /tmp/c4-overlap
nice -n 15 taskset -c "$core" /tmp/c4-overlap A.tsv B.tsv C.tsv D.tsv
```

### Archive results

On the [archived input selections](archive.csv), 9,024 rows pooled across
lane, auxiliary and revisit studies produced these counts.

| Identity | Worker memberships | Shared identities | Shared A↔C |
|---|---:|---:|---:|
| Full literal FEN | 8,744 | 5 | 4 |
| Board with clock | 8,744 | 6 | 4 |
| Board without counters | 8,594 | 12 | 9 |

Only 5 of 8,744 full-FEN memberships were redundant across machines, an
optimistic upper bound of 0.057% on saved root tasks in this sample.
The studies cover different time windows and task types. They do not measure
the potential for transpositions deeper in the search. Opposing clocks and
repetition histories can invalidate a superficially matching strategy.

The synthetic fixture includes duplicated paths, a differing fullmove number,
a differing draw clock, opposite sides and an en passant mismatch. Both the
fixture and archived run are reproducible on a Linux worker.

```bash
p=bench/c4gpu/early/perfpressure
nice -n 15 taskset -c "$core" bash "$p/test.sh"
nice -n 15 taskset -c "$core" bash "$p/archive.sh" > /tmp/overlap.csv
```
