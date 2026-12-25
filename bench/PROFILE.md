# Why does the GPU take longer to prove 1.e4?

**The fastest CUDA setting in this test expanded positions about twice
as fast as single-thread CPU DFPN, but it expanded 17.2 times as many.**
The timing gap follows directly from those two measurements. In a
different CUDA implementation, the persistent reply grid, synchronization
also wasted substantial time. Neither result establishes a hardware limit.

## Time to a verified proof

We started from the position after 1.e4 on an ASUS GX10 (GB10, 48 SMs).
Each search starts fresh with a cap of 20 million stored nodes. These
are unprofiled medians over ten runs after one warmup, through independent
verification and JSON construction. Each proof establishes a win for
Black. Throughput divides reported expansions by end-to-end time and
includes the work spent on branches outside the final certificate.

| Search | Expanded | Proof nodes | Million expansions/s | ms |
|---|---:|---:|---:|---:|
| CPU DFPN, 1 thread | 10,092 | 242 | 6.66 | 1.51 |
| CUDA negamax, 128 lanes | 31,178 | 242 | 1.20 | 26.00 |
| CUDA negamax, 1,024 lanes | 88,755 | 242 | 5.79 | 15.33 |
| CUDA negamax, 4,096 lanes | 173,847 | 242 | 13.46 | 12.91 |
| CUDA negamax, 32,768 lanes | 507,113 | 240 | 23.93 | 21.19 |

The [width sweep](results/profile/latency.csv) shows why expansions per
second can mislead. At 32,768 lanes the GPU reached the highest rate in
the table but took longer than at 4,096. The GPU splits work among
competing branches before the next round of proof propagation. CPU DFPN
can switch branches after a smaller amount of work. The algorithms differ
in other respects too, including transposition handling. Equal certificate
sizes do not imply identical strategies or equal cost per expansion.

## What the counters show

[Nsight Compute metrics](results/profile/counters.csv) cover selected
kernel launches. The two ticket kernels and the reply grid use 1.e4.
The batch kernel searches 400 three-ply inputs at 500k slots with
negamax. The endgame kernel expands NBRvK positions during table
generation, with the completed table checked against the atlas. It is a
comparison workload with different code and data.

| Kernel | Achieved occupancy | Cycles with no eligible warp per scheduler | Active lanes / 32 | Branch efficiency | L2 hit rate | SM throughput | Memory throughput |
|---|---:|---:|---:|---:|---:|---:|---:|
| Reply grid, 240 blocks | 41.64% | 97.36% | 5.97 | 99.91% | 99.79% | 4.50% | 4.44% |
| Reply grid, 48 blocks | 8.38% | 99.29% | 7.74 | 99.52% | 98.74% | 1.03% | 1.61% |
| Ticket search, 256 lanes | 8.39% | 94.39% | 17.85 | 94.37% | 98.77% | 0.24% | 1.48% |
| Ticket search, 4,096 lanes | 8.45% | 95.66% | 21.09 | 97.71% | 98.59% | 3.07% | 13.64% |
| 400 independent roots | 34.83% | 84.66% | 11.67 | 95.51% | 96.48% | 11.91% | 51.79% |
| Endgame expansion | 80.68% | 68.40% | 11.82 | 62.30% | 92.46% | 40.52% | 85.60% |

- **Divergence alone is a poor explanation.** The endgame kernel has the
  lowest branch efficiency and the highest SM throughput. Branch efficiency
  also misses inactive lanes, as the reply grid illustrates.
- **Cache misses and transfer volume do not explain the reply grid gap.**
  In the [Systems trace](results/profile/negamax-systems.txt), eleven
  launches spent 522.25 ms in the search kernel and 0.066 ms in recorded
  copies combined. A high hit rate does not eliminate dependent-load
  latency. Nsight's memory throughput is a composite metric. The explicit
  DRAM throughput metric was unavailable on this setup.
- **The kernels stall for different reasons.** Of active warp cycles,
  74.68% were waiting at block barriers in the original grid. The
  4,096-lane ticket search measured 37.80% barrier stalls and 33.84%
  long scoreboard stalls, meaning waits on data from memory operations.
  These counters cannot be converted directly to recoverable wall time.

## A controlled scheduling change

The [reply grid](../tests/reply_grid.cu) assigns GPU blocks to independent
two-ply continuations. It builds the prefix on CPU. We tried limiting
the cooperative grid to one block per SM and, separately, replacing its
grid barriers and atomic job claims with two kernels. In the split version,
one block propagates top-level costs and lists jobs, then independent
blocks take jobs by index. The host checks completion every eight rounds.
This keeps the tree resident. Kernel boundaries still synchronize rounds.

Every GPU configuration below had the same expansion count, stored nodes,
round count and verified certificate size for each opening. We used
128-thread blocks, four local iterations, spread 1 and trim 0. These are
unprofiled medians in ms of three runs per position after a warmup.
The CPU column uses the same harness as the grid, so its timing differs
slightly from the ten-run measurement above.

| Opening | CPU DFPN | Grid 240 | Grid 48 | Split 240 |
|---|---:|---:|---:|---:|
| 1.e4 | 1.91 | 49.39 | 30.32 | 30.54 |
| 1.d4 | 2.20 | 75.90 | 43.19 | 43.07 |
| 1.d3 | 1.47 | 71.20 | 38.92 | 36.92 |
| 1.Nc3 e6 | 7.00 | 117.51 | 67.26 | 67.18 |
| 1.h4 f5 | 9.35 | 462.44 | 257.79 | 254.79 |
| 1.b4 h5 | 39.04 | 1,049.10 | 627.96 | 634.53 |

Both changes cut the time across all six openings. On 1.e4, the smaller
grid was 1.63× faster despite lower occupancy and a similar *fraction*
of barrier stalls (73.64%). This supports a scheduling explanation but
does not isolate a single instruction. The split version also changes job
assignment. Its [Systems trace](results/profile/split-systems.txt) shows
99.1% of GPU kernel time in reply workers. The corresponding Compute
sample covers only the first worker launch, so it cannot characterize
the entire split search. The earlier ticket implementation still wins
among these CUDA alternatives on 1.e4.

## Reproduction

Use the repository's CUDA build for build/antichess, the CUDA-enabled
[atlas benchmark](README.md) and the Atlas 2 reference directory.
On the GX10 we used Nsight Compute 2025.3.1 and Systems 2025.3.2.
The driver restricts counter access to administrators, so only the
Compute profiling invocations used elevated access. No system settings
were changed. Run the script in an environment with profiling permission.

```sh
bash bench/profile.sh /path/to/compact
bash bench/profile-summary.sh
```

See [recorded outputs](results/profile). Grid timing CSV fields in order
are mode, width, rounds, spread, trim, input index, outcome, ms, stored,
expanded, phases and verified nodes. Index 0 warms the solver, then the
six openings repeat three times. The block suffix is ignored on CPU.
The profile uses the first matching launch per kernel, with native clocks
and no forced cache flushing. The profilers run separately from latency
measurements. The results describe one device, a small opening set and
these implementations. For batch allocation decisions see the
[larger screening study](CAMPAIGN.md).
