# Matched retrograde performance through seven pieces

On one DGX Spark, CUDA produced independently checked rank files
**1.45–2.05 times as fast** as a 20-thread CPU on four tested families.
Both solvers generate predecessors on demand. All 24 processes computed
identical results to the original census. The harness compares every byte
within each pair, and the import checks SHA-256 and all statistics
against the original generation.

Each process starts with one White piece and one Black, then adds one
White piece per layer through six White pieces. Both sides use the same
piece type within each family. Kings are non-royal. Counts include both
players to move and all classes are pawnless.

## Cold process through verification and writing

Medians of three processes, in seconds. Every run writes all six files
to the filesystem. They need not have reached stable storage at exit.
The harness alternates which solver runs first, with CPU first twice.
Only one solver runs at once under an exclusive lock. Other users of
the shared machine, including background file transfers, can add noise.

| Piece | CPU | CUDA | Speedup |
|---|---:|---:|---:|
| King | 57.82 | 40.00 | 1.45× |
| Knight | 56.87 | 30.55 | 1.86× |
| Bishop | 55.15 | 26.94 | 2.05× |
| Rook | 72.44 | 45.40 | 1.60× |

## Final seven-piece layer only

Medians in seconds. The last two columns include the same independent
forward checker in each trial. The median of the sums can differ from
the sum of the medians. The first pair of columns omits this work.

| Piece | CPU solve | CUDA solve | CPU verified | CUDA verified |
|---|---:|---:|---:|---:|
| King | 46.75 | 30.00 | 51.65 | 34.99 |
| Knight | 44.35 | 20.06 | 50.58 | 26.35 |
| Bishop | 41.65 | 16.03 | 49.10 | 23.17 |
| Rook | 59.06 | 34.56 | 64.72 | 40.13 |

The [CPU port](cpu.cpp) parallelizes seeding by event word, distributes
active words dynamically and uses atomic remaining-move counts. The
[CUDA version](solve.cu) retains the predecessor frontier on the GPU.
Each uses a 32-bit state per slot plus two one-bit event masks. The
last layer has 2,399,179,776 slots. That is about 10.2 GB before the
16-bit output, preceding rank file and runtime. CUDA also has a host
output buffer. The host RSS figures in the [measurements](results/matched.csv)
do not count all GPU allocations, even with unified physical memory.
Process seconds and peak host KiB are repeated for all six layer rows.

A closed material graph exposes billions of independent starting
positions. An [opening search](../frontier/MATCH.md) often needs just
one winning child and can abandon the others. The speedups here support
using CUDA for table generation. They do not predict latency on a
single difficult opening.

## Reproduce

Start with a fresh build/paired7 directory on GB10 with CUDA 13,
g++, OpenMP and GNU time. Allow over 42 GB free RAM and 25 GB disk.

~~~sh
OMP_NUM_THREADS=20 bash bench/seven/paired.sh KK NN
OMP_NUM_THREADS=20 bash bench/seven/paired.sh BB RR
bash bench/seven/measure.sh KK NN BB RR
~~~

The measurement script requires completed pairs. A failed trial leaves
no .ok marker. Hashes and pairwise comparisons occur outside the measured
processes. Compression and Rust trace generation are also excluded.
