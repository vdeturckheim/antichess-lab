# Which searches are worth accelerating?

The most useful change on the ASUS GX10 was a short CPU search to decide
which positions deserve more work. CUDA can run the remaining positions
concurrently, but on these openings the CPU can skip much of that work and
still verify almost as many results. This matters when the goal is to
collect many certificates. For a specific position, skipping it is no help.

## Screening 400 roots

![Coverage versus wall time](results/screen.svg)

We took every legal two-ply opening and sampled one legal third move per
opening, twelve times. The 4,800 input rows contain 3,348 distinct FENs.
The samples share positions and are not independent estimates of all
antichess games. Each row below reports the average number of verified
inputs per batch and elapsed milliseconds including unresolved searches.
For each sample we took the median time of three measured trials and the
mean verified count. No result from one batch was available to another.

| Policy | Slots per root | Verified / 400 | Batch ms |
|---|---:|---:|---:|
| CPU DFPN | 1M | 113.50 | 497 |
| CPU DFPN | 2M | 122.08 | 971 |
| Rank, CPU on lower half | 2M | 120.94 | 437 |
| Rank, CPU on lower half, CUDA on upper half | 2M | 121.33 | 490 |
| Rank, CPU on lower 40% | 4M | 129.69 | 689 |
| Rank, CPU on lower half | 4M | 130.53 | 901 |
| Rank, CPU on lower half, CUDA on upper half | 4M | 130.53 | 1,000 |
| CPU DFPN | 4M | 131.75 | 1,939 |

These are the paired **adaptive** runs in the [full summary](results/campaign.csv).
The first pass spends up to 1/32 of each root's slot allowance on DFPN.
It keeps any verified answers and sorts the remaining roots by the smaller
of the root proof and disproof numbers, with shuffled ties. A lower value
suggests that at least one outcome may be cheap to establish. The second
pass starts fresh with the rest of the slot allowance. CPU-only variants
leave the highest scores unresolved. Hybrid variants search those roots on
CUDA while CPU workers tackle the rest. Skipping a position never produces
an answer. Equal counts do not imply identical sets of proofs.

At 2M slots, adding the GPU to the ranked half split bought an average of
0.39 more verified results per 400 at a cost of 52 ms. The unranked
even split verified 117.08 in 527 ms in the control stage. The previously
promising rule that reserves double pushes for CPU verified 116.33 in
622 ms with 192 blocks in the queue stage.

### GPU search variants

- The **ideas** stage shares unfinished estimates in a 128 MiB device
  table. A single atomic record holds a board fingerprint, owner and
  bounded positive proof and disproof estimates. Other roots can use the
  estimates at shallow forks. They supply neither edges nor terminal
  values. A collision can affect ordering. At 2M slots, 192,676 hits per
  batch raised average coverage from 112.33 to 112.50 and time from 801
  to 840 ms. Restricting sacrifice hints to the opening plies also fell
  short of DFPN.
- The **control** stage shares finished subtrees by exact board equality.
  At 2M slots, counter with sharing verified 117.67 in 1,329 ms versus
  117.58 in 1,521 ms without sharing. CPU verified 122.08 in 985 ms.
- The **geometry** stage varied threads per position. At 4M slots,
  negamax with 192 threads verified 120.92 in 1,474 ms. With 32 threads
  it verified 126.92 in 5,007 ms. Extra breadth can cost proof coverage.

## Scaling to 3,200 four-ply inputs

For a separate test we sampled two more legal moves from each two-ply
position using eight new seeds. The 3,200 rows represent 2,911 distinct
FENs. The [scale sweep](results/scale.csv) uses nested prefixes from 400
to 3,200 inputs, so the sizes should not be treated as independent samples.
At 1M slots on all 3,200 rows, CUDA negamax verified 947 in 2.35 seconds,
CPU DFPN verified 1,075 in 3.89 seconds and the ranked hybrid averaged
1,062.33 in 1.71 seconds.

We then tested the CPU-only ranking control on the same full sample.
The [paired follow-up](results/paired.csv) uses fresh trials, including the
following near-time comparison. The 1.1M budget was chosen after the scale
sweep. Reported timings are medians, and counts are means across three
measured trials.

| Policy | Slots | Verified / 3,200 | Seconds |
|---|---:|---:|---:|
| Uniform CPU | 1M | 1,075.00 | 3.829 |
| Ranked CPU | 1M | 1,059.33 | 1.508 |
| Ranked hybrid | 1M | 1,062.33 | 1.722 |
| Ranked CPU | 1.1M | 1,072.67 | 1.657 |
| Ranked hybrid | 1.1M | 1,074.67 | 1.846 |

At 1M, GPU work added three verified inputs on average to ranked CPU
search. Spending 10% more slots on ranked CPU alone beat the 1M hybrid
on both coverage and elapsed time. The hybrid still found two or three
answers per trial that the 1.1M CPU screen missed. This favors spending
the next optimization effort on CPU search allocation. A GPU can still
be worthwhile when those additional, different answers matter.

The CPU sacrifice heuristic trades time for coverage. At 4M in the
three-ply offers stage it averaged 133.25 verified results in 2,438 ms,
versus ordinary DFPN's 131.75 in 1,923 ms. It uses the same attack mask as
counter but keeps DFPN's search and proof thresholds.

## Individual position latency


The [reply grid](../tests/reply_grid.cu) builds the first two plies on CPU
using square-array antichess rules. The GPU schedules independent subtrees
below legal replies, folds completed rounds into the top two levels and
chooses the next jobs by proof costs. The CPU prefix replaced an experimental
device expansion after the verifier rejected an illegal continuation of
1.d3 g5. The initial cause was not established. Only runs with the corrected
prefix are included. A regression checks that Bxg5 is forced.

Each entry below is the fastest three-trial median for that position.
We tried six DFPN thread counts and 72 grid configurations combining two
priorities, three block widths, three round lengths and two settings for
each of two branch filters. All three trials had to verify a win. This
retrospective best case favors tuning. The times apply to this new grid
design. Other GPU designs in [earlier experiments](PRIORITY.md) were faster.

| Opening | CPU ms | Reply grid ms |
|---|---:|---:|
| 1.e4 | 1.88 | 49.00 |
| 1.d4 | 2.20 | 75.80 |
| 1.d3 | 1.45 | 70.23 |
| 1.Nc3 e6 | 6.93 | 116.47 |
| 1.h4 f5 | 9.30 | 456.58 |
| 1.b4 h5 | 38.99 | 1,042.04 |

See [all 468 configuration and position pairs](results/grid.csv). Each run
had 20M slots, a separate warmup and independent verifier replay. Infinite
times mark configurations without three successful trials.

## Five complementary proofs

We selected these inputs **after** finding CUDA wins that baseline CPU
DFPN missed with 4M slots. They test whether different ordering helps.
They cannot estimate a population win rate. All five certificates prove
a win for Black from the supplied position. No claim of discovery priority
is implied. At 4M slots the CPU recovered three by trying moves onto
attacked squares first. Raising the cap to 40M let ordinary single-thread
DFPN prove all five in less time than the selected single-root CUDA runs
at 4M. These runs used the batch worker with one input for CUDA.

| Certificate | Nodes | CPU with offers at 4M | CPU at 40M, ms | Fastest tested batch worker at 4M, ms |
|---|---:|---|---:|---:|
| [1.a4 d5 2.Ra3](results/proofs/a2a4d7d5a1a3.json) | 2,282 | Unknown | 140 | 1,214 |
| [1.b3 Nf6 2.d3](results/proofs/b2b3g8f6d2d3.json) | 1,494 | Win | 104 | 621 |
| [1.c3 c6 2.d4](results/proofs/c2c3c7c6d2d4.json) | 300 | Win | 107 | 626 |
| [1.f4 Na6 2.h3](results/proofs/f2f4b8a6h2h3.json) | 1,678 | Unknown | 196 | 824 |
| [1.h3 f5 2.h4](results/proofs/h2h3f7f5h3h4.json) | 2,394 | Win | 149 | 1,705 |

The [native checker](../tests/replay.cpp) replays the saved JSON against
the square-array move generator without loading the search engine. It
requires one legal winning move, all distinct legal defenses and correct
terminal outcomes. Both checkers conservatively reject repeated placements
with the same turn and nonterminal positions at 99 quiet halfmoves.
A rejection does not establish a draw.

## Reproduce the runs

Use a fresh build directory on an idle GX10 with CUDA 13, OpenMP, a
C++20 compiler and at least 90 GiB free unified memory for the largest
case. Run from the repository root. The driver skips completed CSVs for
interrupted runs. Remove old outputs or use a separate checkout when
changing the implementation.

```sh
bash bench/long-run.sh
rustc --edition 2021 -O bench/campaign.rs -o build/report
build/report build/campaign
build/report build/campaign grid
build/report build/scale
build/report build/paired
```

For analysis without a GPU, unpack the [raw measurements](results/campaign.tar.gz)
and use the same reporter with the extracted directories. The archive
contains input TSVs, final CSVs and separate measurements of the five
selected examples. The short scripts give the compiler flags, mode names
and seeds. A mode's suffix is threads per root, except that queue modes
specify block count. Skip modes have no GPU search. Their suffix identifies
the corresponding hybrid configuration. The benchmark process still
initializes a CUDA context and resets a small device statistics buffer.
The standalone ranked tool runs without CUDA.

Each batch uses 20 OpenMP workers, one single-thread DFPN tree per active
CPU root. The GPU's negamax policy prioritizes child disproof. Counter
also prefers sacrifices onto squares currently attacked by the opponent.
The CPU offers variant applies that preference as a stable move ordering.
A stored slot includes unexpanded siblings. Extra memory for transposition
tables, pending counts and transfer buffers differs by mode. The
[batch harness](../tests/batch.cu) rotates order after a warmup and
measures through independent CPU verification and in-memory JSON
serialization. It excludes startup, initial allocation, statistics
readback and disk output. CPU-only screens spend less total work by
design. These are throughput comparisons at stated coverage levels.

The seven stages have 12 batches × 4 budgets each. The reporter checks
outcomes across all stages by full FEN. Its speedup column divides the CPU
time by mode time at the same slot cap without correcting for coverage.
Stable counts require verification in all measured trials. Extra and missed
are relative to ordinary CPU DFPN in that run. Hits count either reused
subtrees or estimates depending on the mode. A question mark is unresolved.

We developed the modes in stages and rotated within each stage, so compare
times against each stage's local control. Debugging overlapped some initial
control runs. Those batches were rerun separately and only clean timings
are included. The published scripts consolidate the harness revisions.
The three repeats do not establish statistical significance.
