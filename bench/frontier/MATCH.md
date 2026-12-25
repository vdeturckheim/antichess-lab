# Which opening search earns its GPU time?

These trials compare time to a **batch of verified strategies** on a single
ASUS GX10. Each run includes unanswered requests. It verifies every
candidate using square-array rules and serializes it in memory. A timeout,
budget limit or unsafe history earns no credit. We have no per-position
latency for the batched solver. In particular, dividing elapsed time by
the number solved would obscure which positions were difficult.

## Matched budgets

Each cell gives the verified count and median batch milliseconds from
three measured trials after one warmup. The count was constant across
repetitions. These are separate workloads. The 95 replies are farther
down the tree and include many forced tactics.

| Search | 446 children, 500K | 446 children, 4M | 95 replies, 20M |
|---|---:|---:|---:|
| CPU DFPN | 118 / 287 | 140 / 2,245 | 78 / 802 |
| Weighted CPU DFPN | 123 / 216 | 143 / 1,783 | 78 / 687 |
| GPU negamax | 101 / 214 | 135 / 2,051 | 78 / 8,938 |
| GPU material costs | 116 / 650 | 141 / 5,038 | **79** / 6,695 |
| Hybrid, standard costs | 118 / 139 | 140 / 1,189 | 78 / 4,230 |
| Hybrid, material costs | 121 / 473 | 143 / 2,999 | 78 / 5,704 |

The hybrid spends 1/32 of the per-root allowance scouting with CPU DFPN.
It ranks unsolved positions by the smaller of proof and disproof numbers.
Half with high scores go to independent GPU workers while 20 CPU threads
search the rest. Ties are shuffled with a recorded trial seed. GPU kernels
use 128 threads per root. All methods receive the same maximum number of
slots per root at each budget. Search order and the work done per slot vary.

## Did the GPU actually help?

We reran the experiment, holding scouting and routing fixed and omitting
the GPU half. At 4M slots weighted scouting and CPU search alone verified
**the same 143 inputs** in 866 ms. Adding the GPU took 1,016 ms. The
unweighted split also returned an identical set of 140 inputs with and
without the GPU in 1,170 and 1,000 ms respectively.

At 20M on the 95 replies the weighted CPU subset found 77 in 421 ms.
The hybrid found 78 in 4,165 ms. Simply searching all inputs on CPU found
those 78 in 646 ms. Material-weighted GPU search did recover one extra
strategy at the same budget in the first block. This is evidence of
complementary coverage. For these samples the highest priority is
choosing which roots to search. For [dense retrograde tables](../five/)
we measured a consistent CUDA advantage even after verification.

## Reproduce

Use a Linux GB10, CUDA 13, GNU time and OpenMP. Run
`bash bench/frontier/match.sh` followed by `bash bench/frontier/ablate.sh`.
The [harness](../../tests/batch.cu) rotates method order each trial.
Trial zero warms the device. The scripts hold the same exclusive worker
lock as the table generators. [Raw CSV files](match/) give the outcome
vector in [child](children.tsv) or [reply](branches.tsv) order, expansion
counts, cross-root hits and number of GPU roots. In the scout files,
the Skip modes omit the GPU share. The Tight mode routes 40% to the GPU.

The .wall files give whole-process elapsed seconds and host peak RSS in
KiB across all methods, including initial allocations. They cannot
attribute peak memory to each method. A common GPU arena is allocated
for all roots, even in the CPU control. Each slot reserves a 20-byte node
and a four-byte counter. The largest test reserves 45.6 GB for those two
arrays plus about 498 MB for compact proofs, before ancillary state, CPU
storage and allocator overhead. Raising BATCH_PROOF_CAP from 32,768 to
262,144 avoids truncation. Any overflow aborts the run.
