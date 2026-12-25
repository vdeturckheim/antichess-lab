# Why seven bishops can draw against one

The [public probe](../eight.tsv) for
[seven White bishops on a1–g1 against a Black bishop on g8](https://tablebase.lichess.ovh/antichess?fen=6b1/8/8/8/8/8/8/BBBBBBB1_w_-_-_0_1)
returned unknown. In unclocked antichess this is a **draw**. White can
force the entire interaction to end in six plies.

| White offers | Black's only legal move |
|---|---|
| b1–a2 | g8×a2 |
| d1–b3 | a2×b3 |
| f1–c4 | b3×c4 |

The four surviving White bishops on a1, c1, e1 and g1 live on the
opposite square color from Black. They can never be taken. There is
always a quiet move for both sides. Each bishop's 32-square color complex
is connected, so any nonempty proper subset of friendly occupants has
an edge leading to an empty square when no opponents are present on it.
White cannot win and the line above prevents a Black win.

## The full class

Two standalone single-threaded CPU counters agree with the [CUDA census](../large/results.csv)
on the outcomes and greatest optimal distance for both turns. These are
counts of placements, including rotations and reflections. Reaching them
from the initial position is a separate question.

| Side on move | Wins for mover | Draws | Losses for mover | Longest finish in plies |
|---|---:|---:|---:|---:|
| White | 9,656,416 | 11,302,524,032 | 24,097,142,496 | 14 |
| Black | 25,011,614,840 | 10,384,996,608 | 12,711,496 | 13 |

The CPU calculation also reproduces [all lower layers](../results/results.csv)
and extends the [totals](totals.csv) through **ten bishops against one**,
the material ceiling for a side starting with two bishops and promoting
eight pawns. For ten against one, every one of the 8,511,848 White wins
on White's turn takes 20 plies with optimal play. The 13,714,400 Black
losses on Black's turn take 19. The CPU comparison checks aggregate
counts and maxima. It does not compare individual CUDA rank slots.

## A reduction to 32 squares

Call a White bishop **active** if it shares Black's square color. A
**clearance** means White can force Black to take all active bishops.
It gives White a win if every bishop is active, otherwise a draw.
The inactive bishops can neither block nor capture an active piece.
When no captures are available, an inactive bishop could serve as a
waiting move. The following argument shows when waiting is fatal.

1. With no active bishop left the clearance is complete. Otherwise,
   if White is on move and sees Black, White must take Black's last
   piece and loses.
2. If Black is on move and sees no White bishop, Black wins in two
   plies. Pick any active bishop. Two distinct nonaligned squares of
   the same color have a common diagonal neighbor. The dense counter
   checks this for every such pair. Black can move to this neighbor
   because both the route and destination must be empty, else Black
   already had a capture. White must take Black, even if another White
   bishop lies between the chosen one and the destination.
3. Thus White on a clear board must **offer** a bishop. An offer moves
   a bishop onto a diagonal through Black. No other bishop was on that
   diagonal at the start of the turn, so Black's reply is forced. This
   removes one active bishop. Any quiet move leaving no capture, including
   an inactive waiting move, permits the two-ply win in step 2.
4. Black on move with a capture must take a visible victim. White needs a
   clearance after **every** such choice. Again one active bishop is gone.

This gives an acyclic calculation by active count. Failure to clear is a
Black win because the unsuccessful choices above either lose immediately,
give Black a forced win in two, or lead to a smaller failed clearance.

### Why the distances follow

With *k* active bishops and no inactive ones, a White win requires at
least *k* Black turns. A successful offer sequence attains this bound.
That is 2*k* plies with White on move or 2*k* − 1 with Black on move.
Black can resist a losing line no longer, because every Black move in
the strategy captures a bishop.

For a failed clearance at *k* = 1 with White to move, the bishops must
already be aligned, so White loses in one ply. Otherwise White could
offer the lone active bishop. With Black on move, a failed clearance
at *k* = 1 costs two plies. For *k* ≥ 2, White to move loses in at most
2*k* − 1 plies. A non-offer costs at most three plies. A failed offer costs
two plus the bound at *k* − 1. Black on move can win in at most 2*k* − 2,
either by offering the lone Black bishop or by taking a victim that leaves
a failed White clearance. These bounds also apply when inactive bishops
remain. Since both successful all-active counts are positive through
ten, the maximum over decisive placements follows. The one-against-one
exception has a maximum of two plies for either turn.

## Two implementations

[The forward counter](count.cpp) indexes each subset of active White
squares by its combinatorial rank. One 32-bit word records which Black
squares permit White to clear on White's turn. For each White bishop,
generate its unblocked destinations with the Black bishop temporarily
removed. The union of these sets marks all possible Black placements
with a capture. A destination is a good offer if the preceding layer,
with this White bishop removed, allows clearance with Black now there.
White on move succeeds on clear squares that see any good offer.
Black on move permits clearance on attacked squares after excluding
every square from which a bad victim can be captured.

[The inverse counter](reverse.cpp) starts from successful successors
only, on the opposite square color with a different numbering. It uses
a hash map keyed by occupied White squares. Suppose Black has just
captured on *t* and White can clear the rest. Neither diagonal through
*t* contains another White bishop. Restore the victim there and test
each Black origin and its other possible captures. Count each successful
Black-turn position from its least-indexed aligned victim. If a ray
contains several victims, capturing the nearest exposes Black to another
one and fails. This justifies testing even the hidden victims. To recover
a successful White-turn position, also reverse the White move to *t*.
Both paths are open, and the earlier Black square must be free from
attack. The counters share the mathematical reduction but no chess
engine, rank files, indexing code or stored positions.

For *n* White bishops and *k* active ones, each one-complex state
represents **2 × C(32, n − k)** placements. This chooses the color and
the inactive squares. A layer has 32 × C(31, k) one-complex placements,
including *k* = 0. Summing the weighted layers gives 64 × C(63, n)
positions per turn. The seven-active layer uses C(32, 7) = 3,365,856
words. On one Apple M5 Max run, the forward counter through seven
took 0.48 seconds wall time and about 20 MB peak resident memory
with Apple Clang 21 and `-O3 -std=c++20`. This is a specialized count.
The GPU pipeline additionally produces a probeable distance table.

## A sharp bound on synthetic boards

Dropping the promotion limit gives an additional mathematical question.
How many bishops sharing Black's square color can White shed against
one bishop? Both counters give the same [counts for one color](boundary.csv).

| Active White bishops | Clearances on White's turn | Clearances on Black's turn |
|---:|---:|---:|
| 10 | 4,255,924 | 6,857,200 |
| 11 | 998,968 | 2,202,504 |
| 12 | 0 | 189,248 |

A successful White clearance at 13 would require one at 12 on White's
turn after the first offer and capture. Induction excludes every larger
count. Black on move at 13 or more must likewise leave a successful
White-turn clearance after capturing, which is impossible. The sharp
limits are therefore **11 if White moves first and 12 if Black moves
first**. These diagrams exceed the material available in ordinary play.
The last [example](examples.tsv) attains both limits. Black's forced
h1×a8 leaves the 11-bishop White-turn witness, and all following Black
replies are forced.

## Reproduction

From the repository root, run the short check or the full extension.

```sh
bash bench/seven/bishops/verify.sh
bash bench/seven/bishops/verify.sh --full
```

Both commands compile the two counters, check the CUDA totals through
seven White bishops, and [replay](examples.cpp) the public draw, both
eight-piece maximum witnesses and the synthetic 23-ply line. The full
run checks all of `totals.csv` and independently recomputes `boundary.csv`
twice. It took about a minute and a half locally, with peak resident
memory below 1 GB. No GPU or table downloads are required.
