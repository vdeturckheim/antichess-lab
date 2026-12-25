# Single-position proof latency on the GX10

The [subsequent scheduling study](PRIORITY.md) raises GPU coverage to
69 positions. This page records the initial comparison.

The CPU solved 79 of the 400 legal positions after one move by each side.
The best GPU coverage was 55. **321 positions remain unresolved at this
budget.** Results here are about search from one root at a time, with no
books, tablebases or saved answers. A failure to find a proof establishes
nothing about the game-theoretic outcome.

## What changed on CUDA

In the initial screen, the width-4,096 wavefront assigned just 107 tasks per
depth on average. Every participating block still had to meet at each grid
barrier. We tested two designs to reduce that cost.

* `burst` performs local depth-first proof-number search at each fresh leaf.
  The last CLI argument limits branching or terminal expansions per leaf
  (default 8, tested at 4). Forced single moves consume stack space but
  bypass that budget. This produced fewer proofs than plain wavefront.
* `tickets` assigns adjacent lanes to the same part of the tree. All lanes
  read a stable snapshot and split their interval at each fork. One lane
  expands each selected leaf, and the last child to decrement a fork's
  counter propagates the updated proof numbers. This requires three grid
  barriers per batch irrespective of depth. It repeats some selection work
  near the root. For trees larger than 32,768 slots the GPU extracts just
  the strategy before host replay, falling back to the full tree if the
  output exceeds 262,144 nodes.

At width 4,096 the new scheduler averaged 1,012 leaf assignments per batch
across the screen. These are application counters. Wavefront counts tasks
at every depth and tickets counts distinct leaf assignments per batch.
Neither measures hardware occupancy. The timings include all scheduling
and transfer differences, so the speedup cannot be attributed to barriers
alone.

## Results

[Raw results](results/openings.csv) include all failures. Each backend got
one million stored node slots per position. Memory per slot varies and the
cap is neither a wall-clock limit nor an equal byte budget. After screening
all 400, we reran the union of solved positions three times with five
configurations. The repeat column requires a verified proof in all three
runs. Latencies are medians per position followed by the median of paired
ratios on positions solved consistently by both that backend and CPU.

| Backend | Screen / 400 | Repeated / 79 | Time relative to CPU on shared successes |
|---|---:|---:|---:|
| CPU DFPN, 1 thread | 79 | 79 | 1× |
| CUDA tickets, 256 | 55 | 55 | 14.55× |
| CUDA graph, 4,096 | 55 | 54 | 18.97× |
| CUDA tickets, 4,096 | 34 | 34 | 6.36× |
| CUDA wave, 4,096 | 34 | 34 | 20.31× |
| CUDA burst, 4,096 | 26 | — | — |

Every GPU success in the screen was also a CPU success. No tested GPU
configuration beat CPU median latency on any shared repeat success.
The GPU rows cover different subsets, so use paired comparisons.

On the 34 repeat successes shared by tickets and wave at width 4,096,
tickets was **3.21× faster** than wave. Relative to CPU, tickets achieved
2.53× the effective expansions per second, but needed 12.78× the expansions
per proof. Throughput uses verified elapsed time, so it includes CPU replay.
Each statistic is a separate median of position-level ratios. They need
not multiply exactly.

On the separate six-position ladder with a 20-million-slot cap, DFPN and
graph solved all six. Tickets and wave at 4,096 solved five. On 1.e4 the
median times were 1.96 ms for CPU, 7.07 ms for tickets and 22.79 ms for
wave. Both CUDA backends expanded 105,865 nodes there. DFPN expanded 10,092.

## Scope and reproduction

The starting population enumerates all 20 legal first moves and all 20
replies, including the three continuations in the earlier ladder. The
screen is not a held-out set. Single-thread DFPN was selected after trying
1, 2, 4, 8 and 10 threads on that ladder. The CPU uses a closed-proof cache
and a different selection policy and horizon from GPU. Trials are grouped
by backend after a warm-up. The screen and follow-up are fixed-cap tests.
A deeper search could change the ranking. The CPU baseline and independent
square-array verifier are C++ and the GPU kernels are CUDA. The timed path
includes proof construction and verification, excluding FEN parsing, output
writes and startup. Rust summarizes the logs.

Using the [CUDA build](../README.md#build-and-reproduce) on the GX10 with
its ten fast cores numbered 5–9 and 15–19, run from the repository root.

```sh
tests/opening-sweep.sh > build/openings.csv
rustc --edition 2021 bench/openings.rs -o build/openings
build/openings build/openings.csv
```

To inspect a proof directly, set `ANTI_PROFILE=1` for the scheduling
counters on standard error.

```sh
head -1 tests/ladder.fen | ANTI_PROFILE=1 build/antichess tickets prove 20000000 4096
```
