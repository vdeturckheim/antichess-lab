# A matched CPU and CUDA endgame test

**CUDA completed a checked proof in a median 0.991 seconds. The CPU took
2.034 seconds.** This is a 2.05× advantage on one GB10 for bulk retrograde
search with a small material-specific state representation. It says little
about a single opening where an algorithm can avoid most branches.

## What is being proved

Fix a white knight, rook, queen and king against a lone black king. Kings
are ordinary antichess pieces, with captures compulsory. We solve the
**White-win predicate** and the optimal time to termination for every
White win, with either side to move and no move clock. A zero means Black
can avoid losing. It combines Black wins and draws. The input consists of
four published [Atlas 2](../../data/FOUR.md) tables of one fewer piece.
The search reads no five-piece ranks or proof trees.

There are 914,941,440 placements per turn. White wins 312,083,784 when
moving first and 130,435,240 when Black moves first. The longest wins
take 114 and 113 plies respectively. These totals agree with the
[separate five-piece census](results/five-unclocked.csv). Every timed
run checks the entire result against independently generated moves.

## Timings

Each row is the median of four runs on one GB10 with 20 CPU threads.
The matched order was CPU, CUDA, CUDA, CPU, CPU, CUDA, CUDA, CPU.
The three columns are separate medians in seconds. See [raw
measurements](results/race.csv), including the pilot and cutoff trials.

| Algorithm | Independent CPU verifier | Backend | Search | Check | Total |
|---|---|---|---:|---:|---:|
| Dense | General | CPU | 8.589 | 3.056 | 11.645 |
| Dense | General | CUDA | 2.304 | 3.050 | 5.343 |
| Sparse | General | CPU | 1.459 | 3.060 | 4.508 |
| Sparse | General | CUDA | 0.406 | 3.049 | 3.499 |
| Sparse | Ordered rays | CPU | 1.463 | 0.570 | 2.034 |
| Sparse | Ordered rays | CUDA | 0.414 | 0.577 | 0.991 |

The sparse variant switches after two dense rounds. We tried switching
after 2, 3, 4, 8 and 12 rounds and used the fastest common cutoff sampled.
The final matched runs were separate from that selection. With the ray
checker the GPU sped up search by 3.54×. The shared CPU check reduced the
end-to-end improvement. In [separate fresh processes](results/race-cold.csv),
the verified times were 2.035 s on CPU and 1.238 s on CUDA, a 1.64× ratio.
These are single cold-start samples. The first CUDA solve also paid
context startup in each matched block.

The timer starts with the four child tables and static geometry loaded.
It includes working arrays, computation, CUDA transfers, and a CPU
verification of the whole result. It excludes input generation and file
I/O. All runs used the same hardware, CUDA 13.0.88, driver 580.196.07 and
GCC 13.3. A machine-wide lock serialized the large search jobs. Small
background tasks including data compression could overlap. Four repeats
give descriptive timings. They do not establish a universal speed ratio.

The two turns together represent 1,829,882,880 positions. The triangle
index contains 285,919,200 legal rows including residual symmetry.
Host peak RSS in the separate sparse runs was 646,976 KiB for CPU and
706,560 KiB for CUDA as reported by GNU time. Host RSS alone misses
device storage. The sparse device allocations total 944,115,736 bytes,
including two queues and a copy of the last pre-switch White layer,
before static lookup arrays and CUDA runtime overhead. Both CPU and GPU
draw on system memory on this machine.

## A two-ply update

White has four distinct pieces. The black king is the only possible
victim of a White capture. Taking it loses immediately, so any White
win must reach a capture by Black. The [solver](race.cu) works backward
from Black's forced captures.

* Store W for White to move and B for Black to move. W is the winning
  distance in plies. B includes one extra ply, so a White quiet move
  into that state costs exactly the stored B.
* For a Black capture, read the White-to-move continuation in Atlas 2.
  A nonwinning child keeps B at zero. If every capture wins for White,
  B is two plus the longest remaining distance.
* With no capture, Black can move to any neighboring square. If every
  child W is positive, B is two plus their maximum. Otherwise B is zero.
* With a compulsory capture, W is zero. Otherwise W is the smallest
  positive B over the legal moves, or zero if none exists.

One round computes B from W, then W from B. Starting with zeros, a
positive entry requires a finite continuation to an already proven
capture. Each round admits one more Black turn before that capture.
Distances may shrink as more choices become available. Both backends
converge after 33 rounds, including the final unchanged W pass. The
60-round execution limit throws on failure. Every finite distance the
search could generate fits in one byte, since 120 plies plus the largest
four-piece continuation of 110 is less than 255.

### Dense and sparse computation

The dense pass uses ten triangle squares for Black's king and four
six-bit fields for White's pieces. For each turn this gives 167,772,160
slots including overlaps. A White move changes only one field. A Black
move can remap all four. The [CPU](peaks.cpp) and CUDA versions use
the same representation and horizon. Both skip fixed capture values
after the first round.

The sparse pass starts from the White entries changed by the last dense
round. It reverses quiet king moves, accounts for both orientations when
a new anchor is diagonal, and rechecks the worst Black response at each
affected parent. From each improved Black entry it reverses White moves.
If White would have a mandatory capture there, the predecessor is
excluded. Otherwise the new value competes with all earlier offers by
atomic minimum, treating zero as infinity. The [CPU](sparse.hpp) uses
per-thread queues. [CUDA](sparse.cuh) packs four byte values in one
atomic compare-and-swap word and deduplicates queues with bitmaps.
Exceeding a device queue capacity aborts the run.

### Verification

The reference CPU verifier calls the project's square-array move
generator. The [second verifier](fast.hpp) builds its own ordered rays
and checks the equations directly with square occupancy arrays. Each
recomputes the move-to-index mapping and tests the residual diagonal
symmetry. Invalid placements must have zero values. The ray checker
evaluates one of each reflected pair after checking both stored values.

Every positive W has a legal move to a Black state one ply nearer to
termination, and every reply from a positive B satisfies the same
decrease in actual distance. The minimax equations check exact
distances. At a zero W all legal moves avoid White-winning children.
At a zero B Black has a way to avoid a White win. A cycle can therefore
witness avoidance, never a circular proof of victory.

## Reproduction

Use the [Atlas download and unpack instructions](FIVE.md#verify-without-a-five-piece-table-or-gpu).
Only NRQvK, NRKvK, NQKvK and RQKvK are required here. The driver checks
the raw hashes before running.

```sh
src=bench/endgame-study
bash "$src/run-race.sh" build/puzzle-tables > build/race.csv
# Alternatively, run one CPU and one GPU measurement with the ray checker.
bash "$src/run-race.sh" build/puzzle-tables 2 cg
```

The optional cutoff counts dense rounds before switching. Zero selects
the all-dense algorithm. Uppercase C and G request CPU and CUDA with
the standard verifier, lowercase c and g use the ray verifier.
