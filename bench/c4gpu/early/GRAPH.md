# Reducing time between CUDA batches

Each refresh reads checked certificates, rebuilds the graph of positions, combines available strategies and emits the next frontier. On four frozen 1.c4 snapshots, warm refreshes took 28.35 worker-seconds in aggregate, down from 42.77. That is a 33.7% reduction in this stage. The active workers also run [extra CUDA searches](OVERLAP.md) during refresh, so only the time on the critical path can shorten a round.

## Changes

The [graph builder](lift.cpp) indexes full FEN strings in a hash table and preserves sorted path order for status output. Hash collisions require an exact string comparison. It scans the private certificate directory once per refresh. Files arriving after that scan are eligible at the next refresh. The worker has a single writer and stages concurrent GPU results separately.

Once all positions have been registered, up to four OpenMP threads generate legal moves and resolve each edge to a stable vertex address or a missing child. No vertices are inserted or removed in this phase. Propagation and frontier traversal reuse the addresses. The verifier, the order of legal moves, full clocks, repetition checks and the requirement to replay joined proofs remain unchanged.

## Measurements

GNU time elapsed seconds and peak RSS in KiB on four GB10 workers. Each frozen copy included seed, all.tsv and the journal. Unpacked pending JSON files were excluded. Both builds ran with GCC, C++20, O3, native CPU tuning and LIFT_MEMO. The new build enabled OpenMP. Cold runs started with an empty memo. Warm runs reused all direct checks, then rebuilt the graph and replayed the joins. The old build ran first on each worker. Concurrent production jobs and file caching can affect these single observations.

| Worker | Positions | Direct checks | Joins | Cold old / new (s) | Warm old / new (s) | Warm peak RSS old / new (KiB) |
|---|---:|---:|---:|---:|---:|---:|
| A | 535745 | 317370 | 971 | 22.85 / 19.79 | 11.57 / 8.77 | 1210880 / 1067520 |
| B | 617260 | 313703 | 684 | 24.47 / 20.87 | 11.46 / 7.32 | 1620480 / 1433600 |
| C | 591049 | 383256 | 1042 | 26.39 / 20.77 | 10.96 / 6.88 | 1322880 / 1155648 |
| D | 522165 | 254046 | 427 | 14.14 / 12.44 | 8.78 / 5.38 | 1345344 / 1197760 |

The four output directories matched byte for byte except for the build-specific memo. This includes the 3,124 joined JSON files and the status, active frontier and child tables. The counts include repeated work between snapshots and cannot measure progress toward solving the opening.

## Reproduce

From the repository root on a GB10 with GCC, GNU time and libcrypto.so.3, pass a frozen worker directory containing seed, all.tsv and trees/certificates.tsv. The exact research snapshots are transient. The script uses the previous implementation from commit 9024dfe or accepts a second argument pointing to that version of lift.cpp.

```bash
p=bench/c4gpu/early
bash "$p/test-memo.sh"
bash "$p/test-overlap.sh"
bash "$p/bench-graph.sh" /path/to/frozen-worker
```

The optional production build for an overlap worker is shown below. Replacing the executable invalidates the memo and causes one full replay. A build without OpenMP retains sequential expansion.

```bash
g++ -O3 -mcpu=native -std=c++20 -DLIFT_MEMO -fopenmp -I. "$p/lift.cpp" -l:libcrypto.so.3 -o lift.base.new
```
