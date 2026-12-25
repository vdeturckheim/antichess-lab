# All 1,024 patterns without an immediate sacrifice

**Every possible win pattern on ten promotion captures still occurs
when White cannot take the new piece immediately.** Six White
non-pawns suffice. Exactly 212 ordered patterns require six.

Black has a single pawn on the second rank. Both promotion captures
are available. Each has five possible promoted types, including king.
We call a diagram *sheltered* if White cannot capture on either
destination after Black promotes there. This is an extra constraint
on the starting diagram. The game uses ordinary unclocked antichess,
including compulsory captures, stalemate wins and non-royal kings.
Infinite play draws. A pattern records which moves force a Black win.
A draw and a White win both count as a non-win for Black. We make
no claim about reaching the diagrams from the initial position.

[All minimum examples](ordered.csv) · [Pairs with a full set](full.csv) ·
[Original classification](../MIXED.md)

## A sharp example

In `8/1N6/B1B5/1B6/8/8/2p5/1B1N4 b - - 0 1`, Black can take a bishop
on b1 or a knight on d1. White has no immediate capture on either square.

| Destination | Knight | Bishop | Rook | Queen | King |
|---|---|---|---|---|---|
| b1 | Win | Win | Win | Win | Win |
| d1 | No | No | Win | No | Win |

This needs six White men. The example is code 671. Give N, B, R, Q
and K weights 1, 2, 4, 8 and 16 respectively. Add the weights of the
winning moves on the smaller file to 32 times the sum for the larger
file. Here that gives 31 + 32 × 20. File reflection exchanges the
two sets and preserves the win status of each corresponding move.

## What changes under the extra constraint?

| Minimum White men | Unordered pairs | Ordered patterns | Ordered, unrestricted |
|---:|---:|---:|---:|
| 2 | 3 | 4 | 9 |
| 3 | 83 | 159 | 195 |
| 4 | 74 | 145 | 167 |
| 5 | 261 | 504 | 457 |
| 6 | 107 | 212 | 196 |
| **Total** | **528** | **1,024** | **1,024** |

Call a destination *full* when all five promotions win there.
If any White piece attacks the new Black man, White must take it.
This removes Black's last piece and wins for Black whatever the
promotion type. Thus **all 961 ordered patterns with neither set full
already satisfy the new condition**. Their prior lower bounds and
examples carry over unchanged.

The other 63 ordered patterns have a full set on at least one
destination. Every one now needs more White men. Through four White
men there is no sheltered full set. With five White men 24 unordered
pairs involving a full set appear, including the
[unique double-full diagram up to reflection](../TEN.md). This gives
47 ordered patterns. The eight remaining partners of the full set
are **R, NR, BR, NBR, RK, NRK, NBRK and RQK**. For each of these the
[six-man White examples](six.csv) prove attainability. These give the
last 16 ordered patterns.

## Evidence for the lower bound

The [previous census](../PAIRS.md) counted exactly 2,498 diagrams
with one full destination and two with both full among the
113,299,988 sheltered placements of five White men. The other
113,297,488 have no full destination. With fewer men none qualify.

We [re-enumerated](study.rs) by pawn file, off-target White inventory,
permutation of that inventory and the two target types. Skip
placements where either target is attacked. To test a full destination,
only the surviving man on the other square matters. Stop at the
first non-winning promotion. When one side passes, test all five
choices on the other side and count double-full parents just once.
We use [public Syzygy](../../../cross-check/PROMOTIONS.md) under
unclocked WDL semantics. The paired atlas and Syzygy checks in the
previous census supply an independent total.

[All 1,250 representatives](five.csv.gz) are stored as headerless
CSV rows of left winning types, right winning types and FEN. A dash
is the empty set. The independent C++ checker requires distinct
placements with Black's pawn on b2, c2 or d2. Reflection supplies
another 1,250 distinct placements. It regenerates the ten moves,
checks every White reply for an immediate capture and verifies the
outcome of every move against [Atlas 5](../../../five/) ranks. Matching
the independent 2,500 total makes this list exhaustive. Absences in
that complete list establish the lower bound of six for the last
eight pairs.

## Verification and reproduction

The [C++ checker](check.cpp) also checks the no-capture condition on
every ordered example. For the eight larger witnesses we use the
[strategy format](../MIXED.md#two-independent-checks) of the original
classification. Their [prefixes](six.uci.gz) cover 2,861 states with
no safety back edges. Combined replay checked 8,262 distinct
five-piece leaves in 260 material files against published hashes.
A direct, separate check of the final lookup regenerated all **10,240**
moves and probed their public outcomes. The six-man search stops at
witnesses and does not give a six-man population count.

For direct public verification use the [cache setup](../MIXED.md#reproduce)
and run the first command below. The second regenerates the full-set
census and the eight strategies as well.

~~~sh
bash bench/pawn/captures/sheltered/reproduce.sh --ordered
JOBS=4 bash bench/pawn/captures/sheltered/reproduce.sh
~~~

For independent replay the first command lists the required Atlas 5
materials after checking the geometry and strategy edges. Supply the
directory of verified raw or zstd-compressed rank files to check all
leaves. Existing non-full patterns use the [original proof paths](../MIXED.md#reproduce).

~~~sh
mkdir -p build
bash bench/pawn/captures/sheltered/replay.sh > build/sheltered-materials.txt
JOBS=4 bash bench/pawn/captures/sheltered/replay.sh build/pawn/five
~~~
