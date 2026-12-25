# Winning before the clock runs out

[Five-piece puzzles and clock experiments](FIVE.md) include a unique winning
move that changes a 14-ply win to 108 plies under a late clock.

What happens when a player follows a shortest winning line in pawnless
antichess, but the opponent defends by trying to reach a draw on the move
clock? We solve for every initial halfmove clock from 0 through 99.
The starting diagram has no preceding repetition history. We count every
non-overlapping placement in the orientation listed in [Atlas 2](../../data/FOUR.md),
including unreachable positions. Rotations and reflections count separately,
identical pieces are interchangeable, and each side to move counts once.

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
```
