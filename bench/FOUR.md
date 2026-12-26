# Does CUDA speed up four-piece antichess table generation?

This experiment rebuilds all 295 pawnless material classes on one ASUS GX10.
Each solver produces a complete in-memory Atlas 2 table from the material
name alone. No subtable or previous solution is used in search.

## GX10 results

**CUDA took 6.93 seconds versus 23.60 seconds on the tuned CPU** across the
complete census, a 3.41× speedup. CUDA won all 295 comparisons by median
time. This supports using CUDA for bulk generation on the GB10. It does
not establish an advantage for opening proof search.

| Material | Rust CPU, 10 threads | CUDA | Speedup |
|---|---:|---:|---:|
| NKKvK, smallest speedup | 188.39 ms | 113.67 ms | 1.66× |
| NBKvK, longest forced finish | 478.45 ms | 229.52 ms | 2.08× |
| NRvBK, earlier four-piece test | 95.91 ms | 29.07 ms | 3.30× |
| BBvQQ, largest speedup | 34.52 ms | 5.68 ms | 6.08× |

The four trial totals ranged from 23.21 to 24.04 s on CPU and 6.90 to
6.99 s on CUDA. [All paired trials](results/full10.csv) and the
[per-class summary](results/summary.csv) retain the individual results.

| Classes | Rust CPU | CUDA | Ratio of totals |
|---|---:|---:|---:|
| All 295 | 23.598 s | 6.928 s | 3.406× |
| 290 excluding the tuning sample | 23.114 s | 6.788 s | 3.405× |
| 175 three against one | 14.871 s | 4.454 s | 3.339× |
| 120 two against two | 8.727 s | 2.474 s | 3.528× |

The median of the 295 individual speedups was 3.71×. The separate
[20-core control](results/control20.csv) took 23.400 s, slightly quicker
than the 10-core total. That small difference comes from a single control
trial, so the best thread count on the full census remains uncertain.

| Tuning run | Scalar | Explicit NEON |
|---|---:|---:|
| [10 fast cores](results/tune10.csv) | 467.27 ms | 523.41 ms |
| [15 mixed cores](results/tune15.csv) | 519.93 ms | 606.43 ms |
| [20 cores](results/tune20.csv) | 482.97 ms | 578.33 ms |

Tuning times are mean totals for five classes over four warm trials.
Only the child-rank reduction uses explicit SIMD. It still needs scattered
loads and retains partially resolved groups. This tests one NEON strategy.

## Method

Both solvers work on 6,041,750 slots per class, including both turns, absent
pieces and invalid placements. They use the same square symmetries, legal
move rules, distance recurrence, and output representation. Each builds
its own graph. The first piece is restricted to a triangle of ten squares
or absence. Identical pieces can exchange places before choosing the symmetry.
A compulsory capture suppresses every quiet move. Kings have no royal status.

Each terminal gets rank +1 for a mover win or −1 for a loss. Each round
removes resolved nodes. A losing successor solves the parent as a win.
Winning successors can be discarded, and a parent with no remaining replies
loses. All updates become visible together at the end of a round. This
gives the winning side the shortest finish and the losing side the longest
defense. At convergence, remaining valid states draw. The algorithm still
revisits unresolved nodes each round. It avoids regenerating moves and
revisiting solved positions. These results use unclocked play.

* Rust uses Rayon to distribute blocks of 4,096 slots. Each block owns its
  successors and a list of pending changes. The two turns share attack masks.
  The scalar loop removes known winning replies individually. The AArch64
  NEON variant checks four child ranks at a time, removes completely won
  groups, and retains mixed groups containing an unresolved reply.
* CUDA uses a warp prefix sum to allocate successor lists. Each step writes
  live nodes at the front and solved nodes at the back of the next queue.
  A separate kernel commits ranks. Only counts return to the host per
  round. The last copy returns all ranks. The GPU reserves a worst-case
  edge arena of about 1.22 GiB plus rank and queue storage. CPU vectors
  grow on demand and retain their capacity.

## Timing and correctness

The timer covers rank initialization, legal moves, graph construction,
convergence, synchronization, and a full signed 32-bit result in a host
buffer. CPU copies out its ranks and CUDA includes its device-to-host copy.
The warm benchmark excludes compilation, startup, attack-mask setup, initial
arena allocation, reference loading, comparison and disk writes.
It measures generation latency. It does not time a single opening proof,
a table lookup, a full independent verification or compression.

Each class starts with one warm-up per solver. Four measured pairs follow,
alternating GPU first and CPU first. The two searches run serially, with
the classes in C-locale filename order. Each row in the raw output has passed
an exact comparison of every signed rank against the published
[Atlas 2](../data/FOUR.md) data, including zero slots. That release used a
different, full-board CUDA sweep checked with a square-array CPU generator.
The reference is loaded before the timer and never passed to a solver.

The CPU tuning sample was NNNvN, NRvBK, NQKvR, BBvKK and NBRvK. We compared
scalar and explicit SIMD with 10 fast cores, 15 mixed cores and all 20 cores.
The CPU setting with the lowest mean total across those five was selected
before running the full census. The 20-core control is one additional warm
measurement per class. Both CPU and GPU main runs used the same host affinity.
No clock frequencies were locked and other host activity was not isolated.
The numbers apply to these implementations on a single machine.

## Reproduce

The two programs share a Cargo benchmark crate separate from the portable
Atlas probe. Use Linux with Rust, nvcc, GCC, taskset, zstd and GitHub CLI.
The script uses the GX10 CPU numbering in the [machine record](results/machine.txt).
Check the affinity masks before running on other hosts. From the repository root,

```sh
gh release download atlas-v2 -R vdeturckheim/antichess-lab -p pawnless-4.tar.zst
sha256sum -c data/pawnless-4.sha256
zstd -dc pawnless-4.tar.zst | tar xf -
bash bench/run.sh compact run-results
```

To check only the CPU backend or summarize the committed data,

```sh
cd bench
cargo test --release --locked
RUSTFLAGS="-C target-cpu=native" cargo run --release --locked -- ../compact 4 cpu NBKvK
rustc --edition 2021 -O report.rs -o target/report
target/report results
```

The raw CSV files retain trial zero. The report checks pairing, counts
and order before dropping warm-ups. `summary.csv` gives the median of four
timings per solver per class, the single 20-core control, and the ratio
of CPU to GPU medians. Totals sum per-class medians. The four trial totals
are sums by trial index across classes, not separately timed processes.
