# Feeding CUDA on the Kd8 lanes

## What was limiting throughput

In 64 consecutive Kd8 waves on worker B, 2,547 seconds elapsed between the first and last scout starts. The GPU worker reported 323.2 seconds of search and replay across those waves (12.7%). This is a fraction of wall time, not measured GPU occupancy. The separate d6 worker shares the GPU, so it can run during some of those gaps. The preceding 128 graph refreshes averaged about 18.3 seconds. Reducing host work was the first priority.

The [original rank wrapper](../rank.sh) splits a multi-gigabyte file into two temporary files on three out of four waves. The two ranker invocations independently parse the estimates and sometimes the full graph. The [new build](build.sh) generates a single-pass owner-aware variant of [rank-fast.cpp](../../../c4gpu/early/perflab/rank-fast.cpp). It shares the estimate table, optional cascade map and file mapping. The two partitions still have separate first-FEN filters, per-prefix heaps, quotas and random streams. Every fourth wave uses the original script. When either partition is empty, the wrapper discards the partial result and calls the original script.

## Paired selector timings

Two private GB10 worker snapshots, full scout and deep lists at width 49 with 720 and 120 picks respectively. Every selected path and FEN matched byte for byte, including order. A second B comparison used the alternate owner to exercise both partitions. B's alternate comparison is a stress test on the same frozen B files.

| Worker and owner | Scout, old → fused, s | Deep, old → fused, s | Sum, old → fused, s |
|---|---:|---:|---:|
| [A, c1](timing-A.csv) | 16.62 → 5.83 | 3.79 → 2.02 | 20.41 → 7.85 |
| [B, a3](timing-B.csv) | 11.47 → 3.30 | 3.27 → 1.75 | 14.74 → 5.05 |
| [B, c1](timing-B.csv) | 11.10 → 4.32 | 3.00 → 1.72 | 14.10 → 6.04 |

GNU time, C locale, temporary files on tmpfs, nice 15. No other searches were stopped. The fused process shows higher peak RSS including read-only file mappings. The baseline also needs temporary filesystem space outside that RSS. The two scout lists in the snapshots occupied about 3.8 and 3.1 GiB.

The first four full scout-to-scout intervals after enabling the fused selector took 133 seconds on A and 137 seconds on B. The last four before the transition took 170 and 156 seconds. This observational sample includes concurrent load and differing frontier contents. Summing selector times overstates the possible wave savings because deep ranking overlaps scout execution. No conclusion about speed to a complete opening proof follows.

## CUDA limits

[Driver occupancy probe](occupancy.cpp) reads the actual server cubins without submitting a search. [Results](occupancy.csv) give upper bounds, not achieved occupancy. The 48 SMs expose 1,536 threads each. With one 128-thread block assigned to each of 120 roots, even simultaneous residency of every block gives only 20.8% of those thread slots. Terminals, archive hits and variation in proof difficulty lower that further. The ticket loop in src/gpu.cu synchronizes all block threads while only rank-zero members of each subgroup expand leaves. Different root completion times leave a long tail.

Material, bands and negamax (backend codes 12, 13 and 10) use 80 registers per thread without the device transposition table, allowing six blocks per SM and at most 50% thread occupancy. Counter (9) uses 84 registers and allows five blocks. With the device table all four modes use 102–108 registers and allow four blocks, giving a 33.3% upper bound. The table shares only within each launch. The persistent process already holds the large allocation and lookup tables. Adding a second process would consume more unified memory.

The optional [arena wrapper](arena.sh) requests 180, 450, 257 and 120 deep rows for the fixed 10M, 4M, 7M and 15M budget rotation. The 1.8 billion reserved node slots and 480-root cap are unchanged. These limits were verified on both frozen snapshots, with one unique FEN per selected row. Three of four waves increase work, so check verified parent closures and d6 contention before drawing conclusions. This option changes the candidate list, unlike selector fusion.

## Reproduction on Linux

From the repository root, test the selectors, failure fallback and arena sizing with synthetic inputs. The generated ranker requires the current rank-fast.cpp format.

```bash
d=bench/cluster/critical/kernelstudy
bash "$d/test.sh"
bash "$d/build.sh" /tmp/owner-rank
g++ -std=c++20 -O2 -I/usr/local/cuda/include "$d/occupancy.cpp" -lcuda -o /tmp/occupancy
# Run in a new scratch directory with SERVER pointing to a trusted GB10 service binary.
scratch=$(mktemp -d)
(cd "$scratch" && /usr/local/cuda/bin/cuobjdump -xelf all "$SERVER" && /tmp/occupancy ./*.cubin)
```

For a private frozen snapshot, provide estimates, shared.owner, rank.jitter, children.tsv, todo.tsv, latest.tsv and the ordinary selector binary. Copy the existing owner-aware rank.native to rank.original. Put owner-rank and executable rank.sh alongside it. Compare both orders on immutable snapshots.

```bash
export LC_ALL=C TMPDIR=/dev/shm
for selector in rank.original rank.sh; do
  /usr/bin/time -f '%e %U %S %M' nice -n 15 "./$selector" 49 4895 720 estimates ./children.tsv rank.jitter >"scout.$selector"
  /usr/bin/time -f '%e %U %S %M' nice -n 15 "./$selector" 49 4895 120 estimates ./todo.tsv rank.jitter >"deep.$selector"
done
cmp scout.rank.original scout.rank.sh
cmp deep.rank.original deep.rank.sh
```

For a private worker, the owner wrapper replaces rank.native only on A and B. Touch owner.stop to bypass it. For optional arena sizing on any of the four Kd8 lanes, keep the previous wrapper as rank.prearena and install arena.sh as rank.native. The sizing switch is a file named fill-kd8 in that lane. Remove it to restore the next deep selection. Existing job splits remain intact.

## Four-wave arena trial

After installing the fused ranker on A and B, we observed one cycle of four waves per worker with the old 120-root limit. We excluded three transition waves per worker, enabled the new limits, and observed a second cycle. A given wave number uses the same mode and budget modulo four. The samples span consecutive scout starts, including deep work and background operations. A newly assigned root can hit the host archive without a CUDA launch. A signed score is a result accepted by that worker, potentially reused from an archive. It does not necessarily advance an opening proof.

| Metric | [Before](before.csv) | [Wider](after.csv) |
|---|---:|---:|
| Summed worker seconds | 284 | 286 |
| Deep assignments | 960 | 2,014 |
| Signed deep scores | 51 | 58 |
| Signed deep scores per worker minute | 10.77 | 12.17 |
| Signed deep scores on A | 17 | 31 |
| Signed deep scores on B | 34 | 27 |

A separate [lookup](matching.csv) compared the score signs against the live graph by full FEN. It found 46 of 51 baseline signs and 58 of 58 wider signs. Restricting the lookup to identical path keys would have found only 35 and 55. The graph can register an equivalent board under another path. A missing sign is unresolved by this check. The worker validates certificates separately. This comparison does not independently replay the paths or establish priority of discovery.

The [concurrent d6 worker](d6.csv) on B took 141 seconds for waves 4999–5002 and 161 seconds for waves 5006–5009. A's d6 worker underwent a graph-reader migration during the second interval, so its partial window is excluded from that comparison. Scheduler performance varied by worker. Neither the aggregate 12.9% improvement in signed deep scores per worker minute nor the d6 slowdown isolates a causal effect. A larger controlled comparison should include time to verified parent closure in both lanes.

To collect comparable files on an existing worker, set STUDY to this directory, then from the Kd8 lane run the following after the next scout begins. The matching script prints four counts and fails if the status file changes during the read.

```bash
bash "$STUDY/sample.sh" A 5543 5546
bash "$STUDY/match.sh" 5543 5546
```
