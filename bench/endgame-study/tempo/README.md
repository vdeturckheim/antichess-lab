# Three kings, a rook and a 45-ply reciprocal zugzwang

On this antichess board **whoever moves first loses**. Move one White
king from g1 to h1 and whoever moves first wins. Kings are ordinary men.
Neither player has a capture on either board.

| Board, with either side to move | White starts | Black starts |
|---|---:|---:|
| `8/8/1K6/8/8/3r4/8/1K4K1` | loses in 51 plies | loses in 45 |
| `8/8/1K6/8/8/3r4/8/1K5K` | wins in 46 | wins in 50 |

The first board has 18 White moves and 14 Black moves. Each of the
32 choices loses for the player making it. On the second board White
can **win** by playing h1g1, giving the first board to Black. This
explains how to read the switch. The two starts are separate games
with a fresh history, not consecutive turns for one player.

## Scope and sharp bounds

Consider one through seven identical White men against a lone Black
man. Both types range over knight, bishop, rook, queen and king.
For every placement we pair the two starting turns. Write **LL** for
a loss for the mover in both cases and **WW** for a win in both.
Our measure of depth is the **shorter** optimal distance to termination
(DTM) in the pair. Thus a long win on one turn alone cannot set a record.

| Type | Placements | Maximum paired depth | Placements at maximum |
|---|---:|---:|---:|
| LL, reciprocal zugzwang | 108,448,374,040 | 45 | 16 |
| WW, both movers win | 184,174,049,024 | 48 | 384 |

The LL maximum occurs only in KKKvR. The WW maximum is shared by KKKKvR
(272 boards), NNNNNNvK (16), NNNNNNNvK (64) and NNNNNNNvB (32).
All 16 LL record boards have only quiet moves for either side.
Five of the 48 WW record orbits have the same property. In each of
the remaining 43 the Black move must capture.

These are extrema within the specified material and metric. We make
no historical priority claim. The denominator is 1,006,211,889,600
placements in 175 named orientations. Both turns share a placement.
We retain each reflection, count orientations as listed, include
unreachable boards, and make no weighting assumption about actual play.
[Counts by class](counts.csv) and [totals by size](summary.csv)
list the nine joint outcomes with White's turn first. For example, LW
means White loses when starting and Black wins when starting. The
[depth distributions](spectrum.csv) cover every LL and WW board.

## Every switch at the limit

A switch links LL and WW placements of the same material by moving one
piece. Require a legal quiet move in both directions when that color is
given the turn. Score the link by the shortest of the four distances.

* Every switch scores at most 45 since it contains an LL board.
* There are exactly [32 switches](switches.csv) scoring 45. Each of the
  16 LL boards has two, always involving a White king. The 32 WW
  endpoints are distinct and exhaust the KKKvR WW maximum of 46.
* In one LL orbit the distances 51 and 45 become 46 and 50. In the
  other, 47 and 45 become 46 and 46.

[The standalone solver](switch.cpp) independently recomputes one to four
White kings against a rook on the CPU. It reads no tables and uses no
project move generator. It enumerates all rook squares without symmetry,
seeds forced capture outcomes from the smaller family, then processes
solved ranks in increasing distance. A single losing child proves a
win. A loss needs every legal child to be a win. A predecessor with
a compulsory capture never enters quiet propagation. Residual states
are draws after the queue is exhausted. Only after solving does it
project signed ranks to the repository layout. All four files match
the [original hashes](../../seven/results/tables.sha256).

[An additional Rust check](syzygy.rs) probed public
[antichess Syzygy data](https://tablebase.lichess.ovh/tables/antichess/)
using Shakmaty with a fresh clock. The result agreed at
[all 20,396,544 valid stored positions](syzygy.csv) of those four
classes, counting both turns and one of each four board reflections.
This external check covers WDL only.

## What the evidence proves

The full calculation uses the signed ranks from the independently
checked [two- through seven-piece](../../seven/README.md) and
[eight-piece](../../seven/EIGHT.md) tables. We use compulsory capture,
nonroyal kings, victory for no pieces or no moves, and no castling.
The [clock study](../homogeneous/SHARP.md) shows why the unclocked values
also apply here under the ordinary 100-quiet-ply rule from a fresh start.

1. [An OpenMP pass](scan.cpp) checks the SHA-256 of all 175 raw rank
   streams, saves them in memory as signed bytes, and records the
   joint outcomes, maxima, multiplicities and least table index for
   each maximum. Board overlap holes are stored as pairs of zeros.
   The number removed per class before restoring the factor of four
   is 16 times C(63, n−1) for n White pieces.
2. [A CUDA pass](audit.cu) reads the ranks again, accumulates the
   entire paired-depth distribution and verifies the first pass.
   Row and column totals must reproduce the published side-to-move
   census. Every class contributes [two example pairs](examples.csv).
   Bitboard replay checks the 700 lines against the signed ranks of
   [all 93,951 legal choices](checks.csv) at the 7,620 printed plies.
   The displayed lines are illustrations. Their optimality and the
   global upper bounds rely on the exhaustive tables.
3. [Orbit extraction](orbits.cpp) identifies the eight board symmetries.
   [Fifty record orbits plus four switch endpoint orbits](orbits.csv)
   give 108 [compressed strategy certificates](certs), one per turn.
   The [table-free checker](../../seven/certs/check.cpp) reconstructs
   every defensive reply, rejects cycles and verifies the winner and
   worst-case length of each supplied strategy. [Proof statistics](proofs.csv)
   count 2,079,655 nonterminal nodes summed across the individual DAGs.
   A strategy alone gives an upper bound on winning time. It does not
   exclude faster wins.

## CPU versus CUDA on this reduction

On one NVIDIA GB10 with 20 CPU cores, **CUDA was 4.71× faster on the
largest resident table**. This measures the same postprocessing task
on both devices. It does not measure proof discovery or total time to
a verified result.

| White knights vs one bishop | Raw bytes | Best CPU median | Best GPU median | Ratio |
|---:|---:|---:|---:|---:|
| 4 | 40,664,064 | 2.358 ms | 0.280 ms | 8.42× |
| 5 | 487,968,768 | 15.785 ms | 3.007 ms | 5.25× |
| 6 | 4,798,359,552 | 144.457 ms | 29.755 ms | 4.85× |
| 7 | 39,757,836,288 | 1,163.716 ms | 246.827 ms | 4.71× |

[The benchmark](measure.cu) uses one read-only CUDA managed allocation
on the unified-memory host. Each method returns all nine counts before
subtracting holes, both depth histograms and the smallest original
index in each occupied bin. Results must match byte for byte on every
pass. Host wall time includes initializing the reduction, the scan,
merging partials and GPU result readback. Input decompression,
allocation, file reads and result comparison are outside the timer.

After a pilot with static CPU partitions we added two dynamic variants.
The matched run uses 20 pinned OpenMP threads and passive waiting.
The CPU alternatives use one or four private accumulators per thread,
dynamic 65,536-pair blocks or dynamic blocks with branchless indexing.
CUDA uses shared block histograms with or without warp grouping.
One untimed warmup per method precedes six timed rotations, each
method in each order once. We compare the fastest median per device.
See [raw rotations](measure.csv) and [all method medians](timings.csv).
The largest input rates were 34.16 and 161.08 decimal GB/s. Hardware
and compiler choices, distribution of ranks and input residency all
matter. The run used CUDA 13.0.3 with driver 580.196.07, SM 121 and
native ARM CPU code.

## Reproduce

Run from the repository root. The offline check needs C++20, Bash,
gzip, sha256sum and standard Unix tools. It replays all DAGs and
lines, verifies the published accounting, regenerates four tables and
reconstructs every switch. No GPU, network or table download is needed.

```sh
src=bench/endgame-study/tempo
bash "$src/verify.sh"
awk -f "$src/timings.awk" "$src/measure.csv" | diff - "$src/timings.csv"
```

For the additional external WDL check, use the validated cache from
[the public data check](../../cross-check/README.md) and its locked
Rust toolchain. No third-party rank files are redistributed.

```sh
bash "$src/syzygy.sh" build/cross-check/tables
```

The full rerun expects the 175 archives under
`build/seven/{data,large}/PAIR/*.i16.zst` generated by the linked
table drivers. It needs an NVIDIA GPU, CUDA, C++20 with OpenMP,
libzstd, OpenSSL 3, zstd and about 50 GB additional disk. Allow at
least 32 GiB host memory for the census and 64 GiB for the separate
resident benchmark. The script runs families serially for memory
headroom. Our production run overlapped up to four families per pass
on a 123 GiB system and ran the benchmark separately.

```sh
bash "$src/run.sh" build/seven
bash "$src/bench.sh" build/seven
```

Use `ARCH` to override the SM target and `NVCC` to select the
compiler. The resident benchmark defaults to the ARM host flags and
20 cores used in this experiment.
