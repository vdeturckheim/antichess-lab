# Four GB10s on one 1.c4 frontier

**2.62× faster through independent verification** on the best observed configurations. One GPU took 10.94 seconds on average. Four GPUs on one RoCE fabric took 4.18 seconds. Both used batches of 192. The fastest distributed run took 4.10 seconds.

All 16 trials returned identical [verdicts](verdicts.tsv.gz) for 768 distinct FENs. From the mover's perspective there were 95 wins, two losses and 671 unknowns. Zero denotes unknown. These are reproductions on a frozen frontier. They establish no new opening result. The [97 certificates](certificates.tsv.gz) from the last solo run also passed standalone replay. Run `bash bench/cluster/check.sh` from the repository root to check them without CUDA.

| Workers | Scheduling | Batch | Fabric | Mean seconds | Verified/s |
|---:|---|---:|---|---:|---:|
| 1 | Sequential | 64 | Local | 23.75 | 4.08 |
| 1 | Sequential | 192 | Local | 10.94 | 8.87 |
| 4 | Fixed | 64 | TCP | 8.15 | 11.90 |
| 4 | Fixed | 64 | RDMA | 7.09 | 13.68 |
| 4 | Pool | 64 | TCP | 5.89 | 16.46 |
| 4 | Pool | 64 | RDMA | 5.47 | 17.74 |
| 4 | Fixed | 192 | TCP | 4.99 | 19.43 |
| 4 | Fixed | 192 | RDMA | 4.18 | 23.19 |

[Raw measurements in execution order](data.csv). Each row above averages two trials. The distributed sequence ran forward then backward. The solo controls followed in ABBA order. Production searches continued, so GPU contention varied. Treat the apparent above-fourfold scaling at width 64 as noisy. The 192-wide comparison is the relevant one for choosing a configuration.

**Batch size was the clearest lever.** At width 64 the shared queue cut mean RDMA time by 23% compared with fixed assignment. One large batch per GPU was still faster. Next test a longer queue of 192-root batches using persistent GPU workers. Measure the time to close a common parent as well as total proof yield.

**RDMA had lower latency.** The median of the 18 per-peer mean round trips was 8.9 µs over RDMA and 194 µs over TCP. Mean aggregate bulk throughput was 32.1 and 47.1 Gb/s respectively. RDMA finished the wide trial 16% sooner on average, but only a fraction of the 6.50 MB journal crosses the wire. The observed rates would move even the full journal in a few milliseconds. Final merge and replay averaged 61 ms across all trials. Changing GPU load could readily explain the timing gap. Repeat under isolated load before attributing a proof speedup to RDMA.

## What ran

The four nodes act as one job with a single result. A also works on its own GPU. All nodes preload the same immutable [1.c4 snapshot](../c4gpu/early/AUXILIARY.md) in A, B, C, D order. The coordinator sends batch indices. Each GB10 launches FAST_TICKETS bands256 with a three-million-node cap per root, writes proof trees, then checks them with a separate CPU executable. The three peers return their packed JSON journals to A. A replays the combined journal from scratch with an empty memo directory. Each repetition uses fresh working directories for both checks.

- **Solo** runs every batch sequentially on A.
- **Fixed** gives every fourth batch to the same node. At width 192 this assigns one original subtree per node.
- **Pool** gives the next unclaimed batch to whichever worker finishes. Work within a batch stays on its original GPU. There are only four batches at width 192, so a shared queue would have no second assignment.

The timer starts after connection setup, input preload and network probes. It covers process startup for every CUDA search, local replay, journal transfer, merge and final replay. The solo control performs the same two passes. The per-worker finish times include returning results to A. The journal size includes A's local contributions. Clocks are monotonic on A throughout. No shared filesystem, remote GPU memory or global transposition table is assumed.

The Linux rdma-core rsocket and TCP_NODELAY tests use the same single fabric interface and framing. Before each distributed trial three peers concurrently answer 200 four-byte ping requests each after one warmup. Each RTT column is one peer's mean in microseconds. The bulk probe then receives four 8 MiB replies per peer concurrently. Its aggregate application rate includes allocation and copying. This measures the wrapper and host buffers, with no claim about peak link speed, one-sided verbs or GPUDirect.

## Reproduction

Use four compatible Linux GB10 machines on a trusted private network. This benchmark has no authentication. Install CUDA, a C++20 compiler, OpenSSL and rdma-core development libraries. From the repository root on each node run the following in a fresh directory under build.

```bash
p=bench/c4gpu/early
mkdir -p build
d=$(mktemp -d "$PWD/build/cluster.XXXXXX")
cp "$p"/{build.sh,lift.cpp,journal.hpp} "$d/"
NVCC_PREPEND_FLAGS=-DFAST_TICKETS bash "$d/build.sh"
mv "$d/search" "$d/search.cuda"
g++ -std=c++20 -O3 -mcpu=native -fopenmp -I. -I"$p" \
  -DLIFT_MEMO -DLIFT_MAPPED "$p/perflift/lift-fast.cpp" -l:libcrypto.so.3 -o "$d/lift.base"
mkdir "$d/test"
cp bench/cluster/{pool.cpp,run.sh,series.sh,report.sh} "$d/test/"
gzip -dc "$p"/auxiliary/{A,B,C,D}/aux1.tsv.gz >"$d/test/tasks"
cd "$d/test"
g++ -std=c++20 -O2 pool.cpp -pthread -lrdmacm -o pool
```

Set HOSTS to the same four space-separated fabric IPv4 addresses in rank order on every machine. Start `bash series.sh "$rank"` on ranks 0 through 3 together, starting rank 0 first. The optional second argument sets the base port. Allow the following 16 ports. Run `bash report.sh` on A after completion. It prints mean seconds, checked verdicts per second and speedup over the same-width solo run. Use only disposable working directories. The worker replaces its job directory on each batch and requires over 52,000,000 KiB of available memory before starting.

The recorded runs used the deployed binaries from the [ticket](../c4gpu/early/TICKETS.md) and [replay](../c4gpu/early/perflift/README.md) experiments. The series script consolidates the launch commands and retains intermediate journals for inspection. Two shakedown measurements are excluded. A peer initially tried to connect for the next round before A had finished. The coordinator now releases peers after final replay.

The [resident worker follow-up](RESIDENT.md) tests CUDA allocation reuse on a longer queue.
