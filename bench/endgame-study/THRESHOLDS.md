# How long would the draw clock have to be?

Take a fresh position, count consecutive quiet plies and reset the count
after every capture. Let L be the number of consecutive quiet plies that
produce a draw. A capture **on** ply L is in time. Consider pawnless
antichess through five pieces, no prior repetitions, with all placements
and both turns as in the [census](../five/README.md).

| Desired guarantee for every starting position | Smallest L |
|---|---:|
| Preserve unclocked wins, draws and losses | 144 |
| Also preserve the optimal number of plies to termination (DTM) | 144 |
| Allow a win by choosing among locally fastest moves at every winning turn | 152 |
| Keep the win regardless of how those ties are broken | 162 |

The distinction matters when using a distance table to choose a move.
A defender trying to draw can deviate from the line that delays defeat
longest. After such a reply the winner sometimes has time to reach a
capture sooner, even if the new move looks slower in the unclocked
table. The original deadline for ending the game can still be met.

## One diagram separates all four objectives

```text
7K/6K1/8/8/8/8/8/rk1N4 w - - 0 1
```

White has a knight on d1 and kings on g7 and h8. Black has a rook on
a1 and a king on b1. All the kings are ordinary pieces. At L = 100
this is a draw. The [independent calculation](results/envelope.csv)
finds the following exact behavior from a fresh clock.

| L | Optimal result for White |
|---|---|
| Up to 111 | Draw |
| 112–115 | Win in 186 |
| 116–119 | Win in 184 |
| 120–125 | Win in 182 |
| 126–129 | Win in 180 |
| 130–133 | Win in 178 |
| 134 and above | Win in 176 |

For this diagram **112** is enough to win and **134** is enough to
keep the unclocked distance. Yet every strategy restricted to
locally fastest moves loses the win against some defense at L = 151.
Optimal tie-breaking among those moves first succeeds at **152**.
Arbitrary tie-breaking is safe from **162** onward.

The [112-ply line](results/NKKvRK-first.csv) and [two longer
lines](results/policy-first.csv) each stop at the first capture. The
latter pair follows locally fastest White moves, breaking ties first to
minimize the capture deadline and then to maximize it. Black maximizes
the required deadline in both cases. The records use zero for the clock
field because these are unclocked policies. The [three NKKvRK diagrams](ROOK.md#reach-a-favorable-capture-as-fast-as-possible)
requiring 112 plies are exactly the diagrams requiring 152 and 162
under the two policy restrictions. Counting orientations gives 24
positions in each set.

### Why a 50-ply route can beat a 38-ply route

Set L to 144 and follow the [first 122 quiet moves](results/diversion.csv)
from the diagram above. Each White move is locally fastest and still
keeps the original 176-ply deadline. Black steers into a branch where
strictly following the distance table will fail.

```text
8/r7/8/2K5/8/4K3/6N1/1k6 w - - 122 62
```

White has 54 plies to finish and 22 plies to force the next capture.
Of 19 legal choices only the knight move **g2f4** meets both constraints.
Its unclocked win takes 50 plies including the move. The king move
e3d3 gives a 38-ply win without the clock but cannot meet both deadlines.
[The search](diversion.cpp) checks all legal choices and continuations.
The CSV gives the unclocked duration via each move, signed for White,
with zero denoting a draw. A zero under `within_deadline` is a failed
test of the two constraints, without classifying the eventual outcome.

### Independent check from four-piece inputs

[The CPU calculation](envelope.cpp) builds NKKvRK White wins from
forced captures, looking up only four-piece results. With a budget of
one ply only captures work. At each further layer a quiet move uses
the previous budget. White chooses the shortest winning continuation.
Black must lose on every reply and chooses the longest. Each forced
capture uses the unclocked child distance. For L at least 112 this is
exact because the possible [four-piece children](../../data/pawnless-4.csv)
have DTM at most 106. Below 112 even this relaxation fails from the
example. The last new wins arrive at 112, the last improvement at 134.
No value changes at 135, proving convergence by the recurrence.

The program then computes two further quantities from the converged
ranks using an independent move generator. At captures both quantities
are one. For a quiet White move retain only successors reducing DTM by
one. Take the minimum of their first quantities and the maximum of their
second quantities, adding one. At Black turns take the maximum of each
over all moves and add one. Every edge strictly decreases the unclocked
rank. This recursion establishes the two policy thresholds against
every defense. The program checks all roots above DTM 144 and compares
both extremal sets with the final first-capture arrivals.

At L = 144 the [policy counts](results/policies.csv) show 2,080
starting positions where the winner must sometimes depart from
locally fastest play. Another 65,336 allow a winning locally fastest
policy but lose the win under at least one way of resolving ties.
The counts include both turns. By L = 152 only tie-breaking matters
and 5,888 positions remain sensitive to it. At L = 161 only 24 remain.
All these cases occur in NKKvRK White wins. The longest unclocked
Black win in that material takes only 56 plies.

## Why the global floor is 144

A known four-piece example supplies the lower bound.
[Beasley's survey, page 19](https://www.jsbeasley.co.uk/vchess/losingendlit.pdf#page=19)
records Ben Nye's 1999 result under the name Angrim, a 148-ply win with a long wait for conversion.
[Atlas 2](../../data/FOUR.md) already reports 143 quiet plies.

```text
8/8/5B2/4N3/k7/8/8/1K6 w - - 0 1
```

A separate [queue-based calculation](threshold.cpp) reconstructs
the exact first-capture distance over 6,810,144 unclocked White wins
in NBKvK and 27,479,532 quiet edges. White needs one winning child,
Black requires all of them. A forward bitboard pass recomputes every
local equation, including captures. The [histogram](results/threshold.csv)
has 40 positions at 144, with [five representatives](results/threshold-first.csv)
under board symmetries. It reproduces the GPU draw counts at all
100 ordinary initial clocks for these wins.

This lower bound also applies to **exactly five pieces**. Put a White
knight on a4 and move the Black king to a3 with Black to move. The
only legal move a3a4 resets the clock and gives the displayed position.
The [880 such forced predecessors](results/threshold-lifts.csv)
include every choice of added White piece, king origin and oriented
144-ply child for which the capture is the sole move.

Every locally fastest NBKvK White win also reaches a capture by 144.
The first capture must be by Black, since taking the last Black piece
loses. After that capture White has two men left against one. It takes
at least four more plies for Black to remove both White men. Subtract
four from the unclocked maximum of 148. Black wins in NBKvK have maximum
DTM 38. All other [four-piece](../../data/pawnless-4.csv) and
[smaller](../../data/pawnless-3.csv) classes are already within 144.

## Exhausting the five-piece cases

If a position's DTM is at most 144, every locally fastest policy
finishes in time. All finite wins end on a capture by the
[no-stalemate observation](LIMITS.md#no-pawnless-stalemate-with-one-to-four-pieces).
A new draw boundary cannot reverse the winner or turn a draw into a win.

[The higher-rank search](preserve.cpp) reads the SHA-256 matched
five-piece ranks for every material exceeding 144. It visits every
full five-piece index above that cutoff. Every number in the
[output](results/preserve.csv) is measured in the table's own indexing
scheme. A root can have more than one representation. The values in
columns `all`, `some` and `dtm` are floored at 144, so 144 means
**at most** 144 for that class.

At a mandatory capture the four-piece guarantee applies. For quiet moves
decrement both the capture budget and the remaining total deadline.
At a defending turn require success on every reply. At a winning turn
use one of three tests.

* **All** requires success for every locally fastest move.
* **Some** needs at least one locally fastest move.
* **DTM** allows any move preserving the win and fitting the remaining
  total deadline. At the root that deadline equals the unclocked DTM.
  When Some succeeds at 144 the DTM test follows immediately.

For each class start the search at 144 and increment on failure until
the current root succeeds. All previous successes persist by monotonicity.
The DTM cache retains the difference between the remaining total budget
and the local DTM. A smaller capture budget can reuse a failure. A larger
one can reuse a success. Complete keys are compared before reuse.
The same calculation runs with bitboard and square-array legal moves
and two independent child index maps. NKKvRK is the only material which
requires a threshold above 144. Its independent reconstruction above
does not depend on these five-piece ranks.

## Reproduce

Use the [Atlas 2 extraction instructions](FIVE.md#verify-without-a-five-piece-table-or-gpu)
and C++20 with OpenMP. The first check needs only the five listed
four-piece tables and about 2 GiB of RAM.

```sh
target/release/atlas unpack compact build/policy-tables NBKvK NKKvK NKKvR RKvKK NKvRK
OMP_NUM_THREADS=8 bash bench/endgame-study/check-threshold.sh build/policy-tables
```

After [generating the five-piece inputs](LIMITS.md#reproduce), run
the second check on Linux. The separate [Syzygy audit](check-syzygy.sh)
tests the unclocked signs, legal transitions and fresh-clock WDL
of the examples. Syzygy does not certify these nonstandard deadlines.

```sh
src=bench/endgame-study
bash "$src/run-preserve.sh" build/clock-five build/clock-extra > build/policy.csv
diff "$src/results/preserve.csv" build/policy.csv
c++ -O3 -std=c++20 "$src/diversion.cpp" -o build/diversion
build/diversion build/clock-extra/ranks/NKKvRK.i16 | diff - "$src/results/diversion.csv"
```
