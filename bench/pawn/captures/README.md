# A choice of two promotion squares

**Update.** [All 1,024 ordered win patterns](MIXED.md) now have verified
[minimum-material examples](ordered.csv). The counts below refer to the
original study through four White men.

**Every subset of winning promotion types occurs with four White men and
one Black pawn forced to capture.** This holds separately with exactly
one legal destination and exactly two. Some subsets require four White
men in each case.

Take `8/8/8/8/8/8/1p1N4/NNQ5 b - - 0 1`. Black must capture on a1 or c1.

| Black destination | Knight | Bishop | Rook | Queen | King |
|---|---|---|---|---|---|
| a1 | No | No | No | Win | Win |
| c1 | Win | No | No | No | No |

Only **four** diagrams with two targets and four White men yield exactly
NQK. Only two of those split the choices as N and QK, the diagram here
and its file reflection. A No means Black cannot force a win. A draw
also counts as No.

## What was counted

White has one to four non-pawns of any types, including repeated kings.
Black has just a pawn on rank two, with at least one legal capture. The
game uses [antichess rules](https://lichess.org/variant/antichess),
unclocked play and no prior history. Counts distinguish all placements
on the board, treat identical pieces as interchangeable and impose no
opening reachability condition. A winning set lists the piece types
for which Black wins on **at least one** destination. A dash denotes
the empty set.

| White men | One target, diagrams | Sets | Two targets, diagrams | Sets | Distinct unordered pairs |
|---:|---:|---:|---:|---:|---:|
| 1 | 70 | 1 | 0 | 0 | 0 |
| 2 | 21,400 | 14 | 150 | 3 | 6 |
| 3 | 3,217,750 | 28 | 45,750 | 19 | 107 |
| 4 | 317,200,000 | 32 | 6,862,500 | 32 | 174 |

[All counts and examples](capture.csv) · [Destination-pair counts](pairs.csv)

For each target count, the sets found with fewer men persist at larger
sizes through four. The number of sets first appearing with one, two,
three and four White men is therefore **1, 13, 14, 4** for a single
target and **0, 3, 16, 13** for two targets.

* A single target needs four men for NQ, NBQ, BQK and NBQK. These are
  also the last four sets in the [straight-push study](../masks/).
* Two targets need four men for Q, NQ, BQ, NBQ, NRQ, NBRQ, NRK, QK,
  NQK, BQK, NBQK, RQK and NRQK.

In the examples, left and right refer to smaller and larger files.
The FEN determines which destinations exist. In the pair table the
two sets are unordered, sorted by numeric mask with N, B, R, Q, K
valued 1, 2, 4, 8, 16. The two columns describe distinct destinations
and can be equal. Across the whole census 192 of 528 possible unordered
pairs occur. Absence through four men does not imply impossibility
with more material.

## Independent verification

[Forward Rust enumeration](capture.rs) fixes the capture squares, chooses
the other White squares and assigns every role. With one target the
captured piece's type cannot affect the resulting board. Fix it to
knight and multiply by five. For two targets both types matter.
Reflect files and double the counts. Shakmaty generates every legal
capture promotion. [Public Syzygy](../../cross-check/README.md)
supplies the child outcomes, treating cursed wins as wins and blessed
losses as losses under unclocked rules.

[Reverse enumeration](reverse.rs) starts from the independently computed
[Atlas 2 ranks](../../../data/FOUR.md). It tries all eight promotion files
and reinserts the captured man and the pawn. With two possible captures,
group by pawn file and the zero to two White men on neither target.
For each direction there are five possible surviving target types.
Cross the two lists to recover all 25 pre-capture assignments. The
single-man case ends immediately in a White win. The reverse checker
also re-evaluates each published example from its FEN.

For n White men, an edge pawn has one diagonal and 62 remaining squares.
An interior pawn has two diagonals and 61 remaining squares. The
one-target population is `(2 C(62,n−1) + 12 C(61,n−1)) × 5ⁿ`.
The two-target population is `6 C(61,n−2) × 5ⁿ` when n is at least two.

Both methods agreed on **327,347,620 diagrams**, every one of the 129
nonempty winning-set bins, and all 287 nonempty pair bins grouped by
White count. For historical context see the [promotion review](../../cross-check/PROMOTIONS.md).
No priority claim follows.

## Reproduce

From the repository root with Rust 1.95 or newer and the Atlas 2
`.tri` files unpacked in `compact`, run the reverse check alone or
include the independent Syzygy enumeration.

~~~sh
bash bench/pawn/captures/check.sh compact
bash bench/cross-check/fetch.sh
bash bench/pawn/captures/check.sh compact --forward
~~~

## Follow-up

[Destination pairs through five and six alike](PAIRS.md) extends the
census to 443 of 528 possible pairs. [Ten winning promotions](TEN.md)
gives a table-free replay of the unique five-White example up to file
reflection with ten wins and neither immediate capture.
