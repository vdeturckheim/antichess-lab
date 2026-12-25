# All 1,024 promotion win patterns

**Every assignment of win or non-win to the ten legal promotion
captures can occur in antichess.** It takes at most six White non-pawns
against a single Black pawn, and six are necessary in 196 cases.
This is a statement about static diagrams under unclocked play.
Repeated kings are allowed. We impose no opening reachability
condition. A non-win means White can draw or win.

[Look up all 1,024 minimum examples](ordered.csv) ·
[See all 528 unordered minima](minimum.csv) ·
[Replay strategies](replay-mixed.sh)

Consider the last pair we found, **`8/8/8/RB6/8/8/2p5/1KNK1B2 b - - 0 1`**.
The pawn on c2 must take either the king on b1 or the king on d1.

| Capture | Knight | Bishop | Rook | Queen | King |
|---|---|---|---|---|---|
| c2 takes b1 | No | Win | Win | No | Win |
| c2 takes d1 | Win | Win | No | Win | No |

The b1 set is **BRK**, the d1 set **NBQ**. In [ordered.csv](ordered.csv)
this is code **374**. Give N, B, R, Q, K weights 1, 2, 4, 8, 16.
Add the weights for the smaller file to 32 times the sum for the
larger file. A dash means the empty set. Reflect the diagram across
the files and the sets trade places, giving code 715.

## Proof of completeness and minimality

There are 32 possible sets per square, hence 32 × 33 / 2 unordered
pairs allowing equality. File reflection preserves Black's pawn
direction, all legal moves and the number of White men. Each unequal
pair gives two orders, each equal pair one.

| Minimum White men | Unordered pairs | Equal sets | Ordered patterns |
|---:|---:|---:|---:|
| 2 | 6 | 3 | 9 |
| 3 | 101 | 7 | 195 |
| 4 | 85 | 3 | 167 |
| 5 | 237 | 17 | 457 |
| 6 | 99 | 2 | 196 |
| **Total** | **528** | **32** | **1,024** |

Two targets require at least two White men. Exhaustive counts for
[two through four](pairs.csv) and [five](five.csv) establish the
first four rows and rule out all 99 remaining pairs through five.
See the [counting and independent checks](PAIRS.md). At six,
[identical material](six.csv) supplies 14 of these 99 pairs and
[mixed material](mixed.csv) supplies 85. The upper bound only needs
witnesses. We have no full count of six-man White diagrams.

### Can both squares have the same winning set?

Yes, for every subset. The minimum White counts are as follows.

| White men | Exact common winning sets |
|---:|---|
| 2 | ∅, B, NBRQK |
| 3 | N, NB, R, BR, K, BK, NBK |
| 4 | NR, NK, RK |
| 5 | Q, NQ, BQ, NBQ, RQ, NRQ, BRQ, NBRQ, BRK, NBRK, QK, NQK, BQK, NBQK, RQK, NRQK, BRQK |
| 6 | NBR, NRK |

If we also require **neither** square to allow an immediate sacrifice,
only the full set changes. It moves from two to five White men, by
the [ten-promotion result](TEN.md). An attacked destination always
has all five winning types because White must take Black's last man.

## Finding the last 85 pairs

[The Rust search](mixed.rs) fixes a pawn file on the left half of
the board, four White squares away from both targets and a permutation
of their types. In the first pass we used these inventories.

* When all four are identical knights, bishops or kings, any White
  types may occupy the targets.
* When all four are drawn from N, B and K with at least two distinct
  types, either target can hold any of N, B or K.
* When three are identical knights, bishops or kings and the fourth
  is a rook or queen, both targets take the majority type.

Each promotion leaves just the man on the other target, so the left
set depends on the right survivor and vice versa. An immediate White
capture makes a square win all five ways. We skip those cases because
the full set already pairs with every partner. Keep one bit per
candidate winning set, dropping sets once all requested partners
have been found. Every outcome probe eliminates incompatible sets.
The right-hand search only needs partners of the surviving left sets.

These inventories supplied 83 pairs. Broader trials found the last
two. The reproduction script narrows those searches to the successful
inventories. With BBBN away from the targets and R and K on them,
`4B3/8/8/1B6/8/8/2p5/1RNK1B2 b - - 0 1` gives RK and NBRQ.
With BBNR and two kings we obtain the example at the top.

## Two independent checks

[Public Syzygy](https://tablebase.lichess.ovh/tables/antichess/) and
Shakmaty verified **10,240** individual promotions across every
ordered example. A White blessed loss counts as a loss in unclocked
play. The [small diagrams](small.csv) also replay against Atlas 2.
The five-man and six-alike examples use independent rank checks
described in [the census](PAIRS.md).

For the 85 mixed examples the [Rust exporter](pair-prefix.rs) uses
public WDL to choose a strategy. The [C++ checker](pair-check.cpp)
has a separate move generator. It regenerates all ten promotions and
replays [the strategies](mixed.uci.gz) to the next capture. White
taking the sole Black man ends the game. A Black capture leaves four
White men against one Black man. The checker compares those leaf
outcomes to independently generated [Atlas 5 ranks](../../five/).

A winning strategy chooses Black moves and covers all White defenses.
It may share completed subproofs but must never form a cycle. For
every excluded type the strategy chooses a safe White move and covers
all Black replies. Here a return to an active state is allowed because
an endless repetition is safe for White.

The file has ten lines per mixed CSV row ordered by promotion UCI.
After the promotion, tokens are chosen moves in depth-first order.
On opposing turns the checker tries every legal move in ascending
(from-square, to-square) order with a1 numbered zero. It consumes
nothing on repeated states. Each promotion starts with an empty
cache. Replay checked 22,301 states summed over promotions, with
three safety back edges and 7,645 distinct leaves in 106 rank tables.

## Reproduce

For the shortest route to checking every ordered example, follow the
[public cache prerequisites](../../cross-check/PROMOTIONS.md#reproduction).
The last fetch adds 130 focused files (833,102,176 bytes). Third-party
tables stay in the ignored build directory.

~~~sh
bash bench/cross-check/fetch.sh
bash bench/cross-check/fetch.sh --promotions
bash bench/cross-check/fetch.sh --capture-pairs
bash bench/pawn/captures/ordered.sh
~~~

To repeat discovery and reconstruct the strategies, run
`JOBS=4 bash bench/pawn/captures/discover.sh`. The default uses one
worker. The broader exploratory screens used 220 mixed
files in all. The reproduction subset omits unsuccessful inventories.

For independent checks, use [Atlas 2](../../../data/FOUR.md) with
`bash bench/pawn/captures/check.sh compact` and the
[five and six-alike checks](PAIRS.md#reproduce). For the mixed proofs
the first command below checks strategy edges and lists required
materials. Generate those [Atlas 5](../../five/) files, then supply
the directory of raw or zstd-compressed ranks. The final command
checks every file against its published SHA-256 and verifies all leaves.

~~~sh
mkdir -p build
bash bench/pawn/captures/replay-mixed.sh > build/needed.txt
bash bench/pawn/captures/replay-mixed.sh build/pawn/five
~~~
