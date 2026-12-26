# Where CUDA helps in antichess proof search

[Antichess Lab](../README.md) · [Experiment index](../bench/README.md) · [Implementation reference](reference.md)

## Abstract

We measured three workloads on NVIDIA GB10 systems. For a single opening,
CPU depth-first proof-number search (DFPN) finished first on all six
solved positions in an initial four-way comparison. A CUDA kernel later
expanded positions twice as fast on 1.e4 while doing 17 times as much
search. On batches, splitting independent roots between CPU and GPU
sometimes matched CPU coverage in half the time. A control that skipped
the GPU assignment often retained the same proofs. The clearest CUDA
advantage came from exhaustive retrograde analysis. On an ASUS GX10,
CUDA generated all 295 four-piece material classes in a sum of **6.93 s**
against **23.60 s** for multicore Rust. Smaller comparisons through seven
pieces retained an advantage after CPU verification and file output.

![CPU DFPN and CUDA wavefront took 2.37 and 30.85 ms for 1.e4. CPU and CUDA table generation took 23.60 and 6.93 seconds.](figures/latency.svg)

*The two panels use separate units and different algorithms. Sections 2 and 4 give the endpoints and controls.*

## 1. What counts as a result?

[Watkins's solution of 1.e3](https://doi.org/10.3233/ICG-170017) provides
a model for a finite strategy. At an attacker's turn one legal choice
suffices. At a defender's turn the proof must account for every legal
response. These are the OR and AND nodes of
[Nagai's DFPN](https://ndlsearch.ndl.go.jp/en/books/R100000002-I000004327560).
The stopping criterion matters for parallelism. As soon as a successful
choice is found, work on its siblings may become irrelevant.
[Čížek, Balko and Schmid](https://arxiv.org/abs/2511.10339) study
parallel proof-number search on other games. Here we compare local
implementations on one system per experiment.

Captures, including en passant, are compulsory. Kings are ordinary
pieces and legal promotion targets. There is no castling. Losing all
pieces or having no legal move wins. A separate square-array rules
implementation checks every strategy from its supplied FEN, without
earlier repetition history. The opening checker conservatively rejects
nonterminal clocks of 99 or more halfmoves and repeated layouts with
the same side to move. A failed check, cutoff or exhausted budget earns
no proof. An unknown result carries no draw inference.

We use three endpoints.

1. **Single position.** Time from a fresh search to a checked strategy
   serialized in memory. Standard warm trials exclude startup, FEN parsing,
   file writes and a second offline replay.
2. **Batch.** Elapsed time for all inputs, including failures, and the
   set of verified roots. A fast batch can simply have skipped hard roots.
3. **Table.** Time to generate every rank, including moves, graph work
   and output transfer. We distinguish this from process time including
   verification and file output.

## 2. A single root gives parallel workers a moving target

The [CPU backend](reference.md#search-architectures) partitions root moves
among OpenMP workers. Each has a 65,536-entry transposition table with
full board comparisons. The persistent CUDA backend selects, expands and
propagates in device memory. The hybrid assigns independent subtrees to
CUDA and keeps the root decision on CPU. A second GPU design redistributes
work by depth and propagates in reverse order.

[Raw trials](../tests/gb10-architectures.csv) used two CPU threads for
DFPN, 64 descents per worker per round for the subtree methods and
width 512 for the wavefront. The cap was 20 million tree slots per root.
Each cell gives milliseconds to a verified proof. The first five rows
are medians of five warm trials. The final two are single runs.

| Root | CPU DFPN | Persistent CUDA | CPU-directed subtrees | CUDA wavefront |
|---|---:|---:|---:|---:|
| 1.e4 | 2.37 | 181.96 | 104.34 | 30.85 |
| 1.d4 | 3.64 | 116.44 | 117.33 | 68.30 |
| 1.d3 | 2.58 | 210.10 | 121.35 | 40.70 |
| 1.Nc3 e6 | 9.39 | 621.62 | 398.83 | 159.72 |
| 1.h4 f5 | 12.05 | 1,285.88 | 1,236.14 | 527.56 |
| 1.b4 h5 | 46.47 | 12,761 | 12,865 | 2,136 |
| 1.Nc3 | unknown | unknown | unknown | unknown |

Sharing transpositions improved one costly GPU case. On **1.b4 h5**
a width-4,096 device graph proved all five repeats in a median 485.20 ms,
while the plain wavefront at the same width exhausted every run.
CPU DFPN took 47.98 ms in this [isolated rerun](../tests/gb10-graph-focus.csv).
The graph reserves about 1.95 GB of additional storage at this cap.
Equal slot limits leave different memory footprints.

### Why expansion throughput misleads

A separate [ten-trial width sweep](../bench/results/profile/latency.csv)
on **1.e4** compared one CPU thread with CUDA negamax.

| Method | Expansions | Million expansions/s | Proof nodes | Median ms |
|---|---:|---:|---:|---:|
| CPU DFPN | 10,092 | 6.66 | 242 | 1.51 |
| CUDA, 4,096 lanes | 173,847 | 13.46 | 242 | 12.91 |
| CUDA, 32,768 lanes | 507,113 | 23.93 | 240 | 21.19 |

At 4,096 lanes the ratio of expansion counts was 17.2 and the rate
ratio 2.02. Their quotient predicts the observed 8.55-fold latency
ratio. This is an accounting identity. Candidate selection, ordering,
reuse and propagation frequency all changed. The [Nsight measurements](../bench/PROFILE.md)
also show distinct bottlenecks. In the persistent reply grid 74.68%
of active warp cycles waited at block barriers. In a separate negamax
trace recorded copies took just 0.066 ms over eleven launches.

Unified physical memory still permits expensive access patterns. In
[16,384 independent four-piece positions](reference.md#independent-proof-batches)
at 4,096 slots per root, mapped trees took 465 ms, device trees with
a full copy took 50.76 ms and extracting only the strategy took 28.52 ms.
The CPU took 23.58 ms and proved 13,541 roots against CUDA's 13,432.
These figures describe one fixed sample and budget.

### A different search order can change feasibility

At a billion slots a [material-weighted CPU search](../bench/PRESSURE.md)
solved **1.Nc3** in two cold processes taking 11.34 and 13.18 seconds.
Its [119,483-node certificate](../bench/results/pressure/Nc3.json.gz)
started with 1…d5. The successful worker used 721,854,329 stored nodes.
An eight-worker race divided the same budget into 125 million slots
per worker and exhausted it in 3.08 seconds. That run supplies no
time to proof. Later [compact DFPN](../bench/hard-search/trials.csv)
stored unvisited siblings implicitly and also solved 1.Nf3, 1.f4
and 1.h4. Those single observations under varying load are evidence
of feasibility only.

## 3. Does an independent GPU assignment add proofs?

On [all 400 two-ply openings](../bench/BATCH.md) with two million slots
per input, CPU-only DFPN proved 82 in 1,066 ms. Sending the even rows to
CUDA and the rest to CPU proved the same 82 in 549 ms. Swapping the halves
proved 76 in 564 ms. This batch hybrid assigns entire positions to workers.
The single-root hybrid in Section 2 partitions one tree.

A [matched study](../bench/frontier/MATCH.md) tested a more deliberate
assignment. CPU scouting spent up to 1/32 of the allowance per root,
then ranked unresolved roots by the lower of their proof and disproof
numbers. Higher scores went to CUDA. In each cell below the first number
is coverage and the second is **median batch milliseconds**, following a
warmup and three measured trials.

| Method | [446 children, 4M slots](../bench/frontier/match/children-4000000.csv) | [95 replies, 20M slots](../bench/frontier/match/branches-20000000.csv) |
|---|---:|---:|
| CPU DFPN | 140 / 2,245 | 78 / 802 |
| Weighted CPU DFPN | 143 / 1,783 | 78 / 687 |
| CUDA negamax | 135 / 2,051 | 78 / 8,938 |
| CUDA material costs | 141 / 5,038 | **79 / 6,695** |
| Hybrid, standard costs | 140 / 1,189 | 78 / 4,230 |
| Hybrid, material costs | 143 / 2,999 | 78 / 5,704 |

The decisive control held routing fixed and skipped the GPU assignment.
On the [446 children](../bench/frontier/match/children-scout.csv),
weighted CPU work alone verified the **same 143 inputs** in 866 ms
as the concurrent run in 1,016 ms. On the [95 replies](../bench/frontier/match/branches-scout.csv)
the GPU added a proof to 77 CPU successes. Searching all inputs on CPU
also produced those 78 in 646 ms. The 79th GPU result in the first block
shows that different search orders can complement one another.

The [broader sample](../bench/results/campaign.csv) included twelve batches
of 400 third moves with 3,348 distinct FENs. At four million slots, the
ranked CPU half averaged 130.53 proofs in 901 ms. Adding CUDA averaged
130.53 in 1,000 ms. The [sampling procedure](../bench/CAMPAIGN.md)
allows repeats, and equal means do not imply equal proof sets.

## 4. Exhaustive propagation changes the result

Every state in a table needs an outcome, even when a neighboring state
already has a winning move. Four-piece solvers build symmetry-reduced
graphs, remove resolved states in rounds and copy all ranks to the host.
Five-piece solvers use a reverse graph. The seven-piece implementations
generate predecessors on demand to avoid storing billions of edges.

| Scope | Hardware and endpoint | CPU | CUDA | Evidence |
|---|---|---:|---:|---|
| All 295 four-piece classes | GX10, sum of median generation times | 23.598 s | 6.928 s | [Four alternating pairs per class](../bench/results/full10.csv) |
| Five pieces, NBKvNK | GX10, median process through verification and output | 14.85 s | 9.25 s | [Three pairs per class](../bench/five/timing.csv) |
| One through six White bishops vs a bishop | DGX Spark, median process through verification and output | 55.15 s | 26.94 s | [Three pairs per family](../bench/seven/results/matched.csv) |

CUDA won [all 295 four-piece comparisons](../bench/FOUR.md) against
ten-thread Rust. Excluding the five tuning classes gave 3.405× versus
3.406× overall. A separate 20-core control totaled 23.400 s.
Every rank matched Atlas 2 outside the timing interval.
With checking included, speedups over 20-thread CPU implementations ranged
from [1.39–1.61× for four five-piece classes](../bench/five/README.md#matched-cpu-and-gpu-measurements)
to [1.45–2.05× across four homogeneous families](../bench/seven/MATCH.md).
The latter two samples cannot estimate the full distribution of material
classes. The [endgame paper](endgames.md) describes the independent checks.

## 5. Reproduction and limits

Start from the repository root on a Linux GB10 with OpenMP, CMake,
a C++23 compiler and CUDA 13. Set up the optional offline checker as in
the [reference](reference.md#proof-semantics) for the architecture script.
The batch harness can reserve over 45 GB for the common device arena
alone. See the [memory accounting](../bench/frontier/MATCH.md#reproduce)
before increasing budgets. Process RSS omits device allocations.

~~~sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DENABLE_CUDA=ON \
  -DCMAKE_CUDA_COMPILER=/usr/local/cuda/bin/nvcc -DCMAKE_CUDA_ARCHITECTURES=121
cmake --build build -j
CONFIGS="dfpn/2 native/64 hybrid/64 wave/512" bash tests/architectures.sh > build/ladder.csv
bash bench/frontier/match.sh
bash bench/frontier/ablate.sh
~~~

The [four-piece](../bench/FOUR.md#reproduce), [five-piece](../bench/five/README.md)
and [seven-piece](../bench/seven/MATCH.md#reproduce) harnesses have
different data and disk requirements. Preserve method order, trial zero,
affinity masks, budget and verifier when repeating a comparison.

These samples include tuning positions. The methods have different
memory costs, and we lack matched energy measurements. We recommend CPU
DFPN for the tested individual roots, with ranked CPU search as a control
for any batch deployment. CUDA is well supported for bulk retrograde
generation. A stronger single-root comparison would test a new scheduler
on untouched positions at matched peak memory, report the full outcome
vectors and retain every failed attempt.
