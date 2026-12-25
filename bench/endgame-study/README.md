# Winning before the clock runs out

* [The five-piece census](LIMITS.md) covers fresh-clock outcomes,
  the longest wait for a capture and the maximum delay across clocks.
* [A study of four deadlines](THRESHOLDS.md) explains how one position
  needs 112 plies to keep a win, 134 to keep its distance, 152 to use
  locally fastest play and 162 to allow arbitrary tied choices.
* [A 176-ply win](ROOK.md) reconstructs the full clocked game, including
  every optimal move count.
* [A tie-break that draws](TIES.md) shows two locally fastest moves
  with different outcomes.
* [Five-piece clock experiments](FIVE.md) find seven diagrams where a
  deadline adds a hundred plies to the fastest win.
* [A 144-ply clocked win](LONGEST.md) includes a complete optimal line
  reconstructed from three four-piece tables.
* [A 96-ply first sacrifice](BBKK.md) depends on the clock differing by
  a single ply.
* [CPU versus CUDA](RACE.md) compares time to an independently checked
  White-win table on one GB10.

What happens when a player follows a shortest winning line in pawnless
antichess, but the opponent defends by trying to reach a draw on the move
clock? We solve for every initial halfmove clock from 0 through 99.
The starting diagram has no preceding repetition history. We count every
non-overlapping placement in the orientation listed in [Atlas 2](../../data/FOUR.md),
including unreachable positions. Rotations and reflections count separately,
identical pieces are interchangeable, and each side to move counts once.

## All 100 clocks

Among the 295 classes, every class has a position where a late clock
turns a decisive result into a draw. In 188 classes some surviving result
takes longer. In 204 classes the choice among equally fast moves can
change a win to a draw. These counts include all starting clocks.

The first delay occurs at clock 5. The maximum is **40 extra plies**,
seen only in NBKvR. The number of slower wins peaks at clock 95. At clock
99 any quiet move draws, so every surviving win must already have reached
a reset or terminal boundary and suffers no delay.

| Initial clock | Newly drawn | Slower | Must deviate | Tie-sensitive | Max extra plies |
|---:|---:|---:|---:|---:|---:|
| 0 | 448,752 | 0 | 3,632 | 1,064 | 0 |
| 5 | 514,296 | 312 | 6,456 | 2,288 | 2 |
| 25 | 2,350,548 | 70,820 | 79,012 | 13,568 | 18 |
| 50 | 10,306,832 | 1,380,020 | 1,463,932 | 190,316 | 22 |
| 75 | 29,717,196 | 3,770,536 | 4,637,616 | 2,226,320 | 30 |
| 95 | 82,038,428 | 20,021,148 | 22,642,900 | 10,728,046 | 40 |
| 99 | 2,725,957,664 | 0 | 0 | 0 | 0 |

Each row uses the 5,342,712,184 originally decisive positions, including
wins and losses for the mover. The slower column is a subset of must
deviate. See [all clocks](results/four-summary.csv),
[compressed per-class data](results/four-clocks.csv.gz) and
[run timings](results/four-runtime.csv).

### A rook sacrifice that waits

In `8/7N/8/8/3r4/8/1K6/B7 b - - 97 1`, Black moves the only black
piece, a rook. Without a clock, d4e4 wins in four. With a clock, that
move draws. Only d4a4 wins and it takes 44 plies. The [CPU audit](late.cpp)
enumerates all legal play through the first capture, then consults the
shorter three-piece continuation. It reproduces the maximum gap separately
for each number of pieces held by the eventual winner.

| Winner's pieces | Class | Unclocked plies | Clocked plies | Delay |
|---:|---|---:|---:|---:|
| 1 | NBKvR | 4 | 44 | 40 |
| 2 | BBvRK | 8 | 46 | 38 |
| 3 | BBQvK | 12 | 50 | 38 |

## Four-piece results from a fresh clock

Of the 5,731,091,520 placements and turns in 295 material classes, only six
classes can require 100 or more plies to end the game. The original Atlas
published a quiet-distance census. Here the GPU solves a different objective,
minimizing total plies to a win with the clock enforced. A separate CPU
graph checks the results. From a fresh clock, all other classes can follow
any shortest winning policy safely, since the distance to termination
decreases on every defensive reply as well.

| Material | Unclocked wins now drawn | Unclocked losses now drawn | Must depart from fastest play | Tie-sensitive |
|---|---:|---:|---:|---:|
| NBKvK | 314,596 | 134,052 | 0 | 0 |
| NKKvK | 40 | 64 | 0 | 0 |
| RQKvK | 0 | 0 | 3,632 | 1,064 |
| BRKvK, NBQvK, NNQvK | 0 | 0 | 0 | 0 |

The 448,752 decisive positions that become draws agree with the original
[quiet-distance totals](../../data/pawnless-4-quiet.csv). No surviving
position takes longer to win under optimal clock-aware play from a fresh
clock. That fact conceals a practical hazard in RQKvK.

- In 3,632 positions the winner must sometimes take a move that looks slower
  on an unclocked table. Restrict the winner to locally fastest moves at
  every decision and the defender can draw.
- Another 1,064 positions admit both a safe and an unsafe way to break
  ties among those locally fastest moves. These are disjoint from the 3,632.
- In both cases the original worst-case deadline remains attainable.
  When the defender chooses a line that loses more quickly in the absence
  of a clock, the winner can spend the saved plies on a safer route.

### A concrete decision on ply 83

Start with `8/8/k7/8/6R1/8/6Q1/K7 w - - 0 1`. White can force a win
within 108 plies. The [witness](witness.csv) follows one defense that
punishes locally fastest play. After 79 plies, Black's b5a5 shortens the
unclocked deadline by two plies compared with best delay. After 82 quiet
plies the position is `8/5R2/8/1k6/4K1Q1/8/8/8 w - - 82 1`.

| White move | Plies without clock | Plies with clock |
|---|---:|---:|
| g4h4 | 24 | 30 |
| f7e7 | 26 | 26 |
| f7f3 | 26 | 26 |

Only the last two moves meet the original deadline of 26 more plies.
The queen move still wins with a later correction. The witness lists
every unclocked win-preserving alternative at that decision. The line
illustrates the result. [The separate CPU checker](witness.cpp) evaluates
all legal defenses by memoized deadline search, using the Atlas ranks as
certified bounds. It also computes minimum and maximum forced quiet spans
on the directed acyclic graph of locally fastest winner moves and all
legal defensive replies. It verifies the counts independently of the
clock-layer algorithm.

## How large can a delay be?

Write `t = 99 − h` for the number of safe quiet moves remaining. A
clock-aware winner must reach a capture or terminal within t + 1 plies.
The three-piece continuation then takes at most 47 plies. A slower win
must have originally taken at least t + 1 plies, since an earlier forced
finish would automatically fit. Thus the delay is at most 47 plies.
The winner is always the player on move at the terminal, so the two
durations have the same parity. This tightens that ceiling to 46.

A further bound depends on how many pieces the winner holds. Every
pawnless player with one to three pieces has a legal move. Any friendly
piece in the interior has at least four possible destinations one step
away or one knight jump away, and at most two friendly blockers. With
all the pieces on the rim, every piece except a corner rook can enter
the interior. If a corner rook is blocked by friends, those adjacent
pieces can enter the interior. An available enemy target already gives
a legal capture.

For a slower win, the defender must be able to delay the first capture
for at least t + 1 quiet moves against an unclocked fastest strategy.
Otherwise that strategy would complete safely given the three-piece
bound. The winner still has k pieces, requiring k captures by the
defender and at least 2k − 1 more plies. Hence the unclocked distance is
at least t + 2k and the delay is at most 48 − 2k. For k = 3 the first
capture must remove one of the winner's pieces, so the remaining
winner moves next. Their distance is even and thus at most 46. This
further reduces the delay ceiling to 40 by parity.

## Model

Captures are compulsory. Kings are ordinary pieces. A player without
pieces or legal moves wins. A capture resets the clock to zero. The 100th
consecutive quiet ply draws. This is an explicit study convention with
no inherited repetition rights. For a reproducible boundary condition a
quiet move at clock 99 always draws, while a mandatory capture at clock 99
can still win. Only pawnless positions occur here.

Let DTM be plies to termination when the winner minimizes time and the
loser maximizes it. Distances always count from the position in question,
including the next move. An unclocked draw stays drawn. An unclocked
decisive result may become drawn but cannot reverse. A decisive
clock-aware strategy cannot cycle. Its distance decreases at every ply,
a capture permanently reduces material, and returning to an identical
position with a higher clock can only worsen the winner's guarantee.

For each decisive position the new solver stores the clocked DTM and
two booleans. One asks whether some policy using only locally unclocked
DTM-optimal winner moves can still force a win. The other asks whether
every such policy can. Both quantify over all legal defensive moves.

1. At a loss for the mover, every legal reply must still lose. One draw
   suffices for the defender. Otherwise take one plus the maximum child
   distance. Each boolean requires every reply to pass.
2. At a win for the mover, take one plus the minimum child distance among
   available wins. If none survive, the result draws. For the booleans
   consider only unclocked shortest winner moves, combining by logical OR
   and AND respectively.
3. A quiet move uses the layer one step nearer the limit. A capture uses
   the fresh-clock value after removing a piece. In a four-piece study
   every capture leaves at most three pieces, which always finish within
   [47 plies when decisive](../../data/README.md) under optimal play.
4. Any unclocked DTM no larger than the remaining safe quiet allowance
   can be accepted immediately. The defender cannot prolong play beyond
   that bound against a locally fastest strategy.

The [CUDA code](clock.cu) uses bitboards. Its CPU checker reconstructs
square-array positions, generates legal successors, re-encodes by scanning
for each piece, checks the original Bellman equations and then checks
every decisive rank in each clock layer. An induction from the capture
and terminal boundaries validates the rolling computation. Draws in the
original ranks are invariant. The results depend on the independently
verified unclocked input, and both implementations use the stated clock
convention.

Related public tools include [the antichess DTW API](https://github.com/tolius/antichess-tb-api),
which differentiates wins affected by the 50-move rule, and
[the variant tablebase API](https://github.com/tolius/variant-tb-api),
which describes reduced DTZ data. The question here concerns optimal
finish time and policy robustness for each clock. We make no priority
claim.

## Reproduce the four-piece study

The GB10 runs spent a summed 373 s in setup and reference-graph
construction, 229 s in CUDA evaluation and readback, and 199 s in
CPU comparison and reporting. These stages perform different work.
Timings exclude generation and hash checks of unclocked tables and
process overhead. The checker uses 20 OpenMP threads.

Use Linux, CUDA 13, a C++20 compiler with OpenMP, Rust, and 23 GB of free
disk. Commands assume the repository root. The defaults target GB10,
`/usr/local/cuda/bin/nvcc` and 20 CPU threads. Override `ARCH`, `NVCC`,
`OMP_NUM_THREADS` or `CLOCK_DIR` as needed. The driver verifies input
hashes and checkpoints one CSV per class. Use a new output directory
after changing code, and remove any partial raw file before resuming.

```sh
dir=build/clock-study
src=bench/endgame-study
# Quick audit for the six relevant fresh-clock classes.
bash "$src/run.sh" BRKvK NBKvK NBQvK NKKvK NNQvK RQKvK
c++ -std=c++20 -O3 "$src/witness.cpp" -o "$dir/witness"
"$dir/witness" "$dir/tables/RQKvK.i16" | diff - "$src/witness.csv"
# All 295 classes, including those already completed.
bash "$src/run.sh"
rustc --edition=2021 -O "$src/aggregate.rs" -o "$dir/aggregate"
"$dir/aggregate" data/pawnless-4.csv "$dir/clocks.csv" > "$dir/summary.csv"
diff "$dir/summary.csv" "$src/results/four-summary.csv"
bash "$src/export.sh" four "$dir"
# Independently check the three maximum gaps.
c++ -O3 -std=c++20 "$src/late.cpp" -o "$dir/late"
"$dir/late" "$dir/tables" NBKvR '8/7N/8/8/3r4/8/1K6/B7 b - - 97 1'
"$dir/late" "$dir/tables" BBvRK '8/3B4/8/8/7B/8/8/r1k5 w - - 96 1'
"$dir/late" "$dir/tables" BBQvK '4k3/8/8/8/8/8/1QB2B2/8 w - - 96 1'
```
