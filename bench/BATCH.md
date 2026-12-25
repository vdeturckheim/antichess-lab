# Can CUDA help prove a batch of openings?

On the ASUS GX10, running CPU DFPN and CUDA concurrently finished a batch
in **549 ms versus 1,066 ms** for DFPN alone with the same 82 independently
verified results. This was sensitive to which roots went to the GPU.
Exchanging the two halves cost six proofs. This is a throughput experiment.
No position receives help from the CPU and GPU together in the split modes.

## Full two-ply population

Each cell gives verified roots out of 400 and median milliseconds for the
entire batch, including all unsuccessful searches. Each root has its own
storage allowance. A slot is a tree node, including unexpanded siblings.
The CPU also has its transposition tables. These are neither equal total
memory nor equal expansion budgets.

| Slots per root | CPU | CUDA negamax | CUDA counter | Counter with sharing | GPU even | GPU odd |
|---:|---:|---:|---:|---:|---:|---:|
| 100k | 43 / 58 | 12 / 46 | 26 / 121 | 29 / 102 | 27 / 32 | 28 / 30 |
| 500k | 71 / 263 | 55 / 188 | 64 / 455 | 65 / 380 | 68 / 144 | 58 / 141 |
| 1M | 79 / 535 | 69 / 387 | 76 / 766 | 76 / 632 | 78 / 291 | 70 / 275 |
| 2M | 82 / 1066 | 76 / 782 | 81 / 1499 | 81 / 1349 | 82 / 549 | 76 / 564 |

The CPU can also trade coverage for time. At 1M it already gets 79 in
535 ms, beating the 76 from GPU negamax at 2M in 782 ms. GPU counter with
sharing at 2M comes within one proof of CPU DFPN but takes longer.

## Implementation

- CPU runs 20 OpenMP workers with dynamic scheduling, one DFPN tree per
  active worker. CUDA launches one persistent 128-thread block per root.
  Threads split competing branches and propagate proof numbers locally.
  This removes grid-wide barriers between unrelated roots.
- The split assigns zero-based even or odd rows from tests/replies.cpp to
  CUDA negamax, leaving the rest to all 20 CPU workers concurrently.
  Move enumeration determines this split. The two assignments expose
  sensitivity to that ordering. Neither uses prior results for routing.
- Shared counter uses a fresh 2²¹-slot device table. It publishes solved
  subtrees after propagation, checks exact piece placement, turn and en
  passant, and only accepts hits from other roots. The referenced nodes
  live for the entire batch. At 2M there were 2,612 median hits. Timing
  differences also include changes to kernel compilation and scheduling.
- Each candidate strategy goes through the independent square-array
  antichess verifier from its own root, including clock and path checks.
  Reuse supplies candidates before verification. Unknowns include draw
  risks and are never counted as draws. A contradictory verdict or
  overflow of the compact 32,768-node certificate buffer aborts the run.

## Unified memory on the GX10

In a separate run with 2M slots per root, memory variants returned identical
400-character outcome vectors to their respective baselines. The CPU
control took 1,050 ms for 82 proofs. Values below are median milliseconds.

| GPU search allocation and CPU handoff | GPU only (76) | GPU even + CPU odd (82) |
|---|---:|---:|
| cudaMalloc, copy compact proofs | 779 | 547 |
| cudaMallocManaged, replay directly from tree | 792 | 551 |
| cudaMalloc, pack into mapped host buffers | 775 | 569 |

The managed tree skips extraction and the result copy altogether. The
mapped compact path still copies an array of sizes. Both wait for GPU
writes to finish before CPU verification. Neither showed a consistent
speed advantage. The GPU-only copy control had one 1,655 ms outlier.

One additional pilot placed the entire tree in mapped pinned host memory
(cudaHostAllocMapped). GPU-only took 9,294 ms versus 763 ms for the copy
control. We stopped early and retained one complete measured round after
warmup. Treat this as a warning about this particular allocation path.
We did not profile the cause.

## Reproduce

Run `bench/batch.sh >build-batch.csv` at the repository root on an idle
GX10 with CUDA 13 and OpenMP. The two memory experiments write separate
files under build/open. The executable reserves large alternate arenas
for comparisons, so allow over 40 GB of free memory. The direct mapped
pilot can be slow. The archived runs used successive revisions of the
same harness as memory modes were added.

Timings include input transfer, search, proof extraction where applicable,
CPU verification and JSON serialization in memory. They exclude startup,
initial arena allocation, post-run statistics and disk I/O. Trial zero
warms up each mode. Order rotates each round. Tables use three measured
rounds unless indicated. The last CSV field follows generator order with
W and L relative to side to move and ? for unresolved positions.

See the raw [batch](results/batch.csv), [unified](results/unified.csv)
and [pinned pilot](results/mapped.csv) runs.
