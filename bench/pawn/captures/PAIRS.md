# When either promotion capture is legal

**Update.** [The mixed six-man follow-up](MIXED.md) fills all 85 gaps
from this stage. The [complete lookup](ordered.csv) includes every ordered
pattern and its minimum number of White men.

**Two diagrams out of 674,812,500** let Black win with all ten
promotions without offering an immediate capture on either square.
They are file reflections of each other. The [study and replay](TEN.md)
give a proof for every move.

This count fixes five White non-pawns and one Black pawn with two
legal captures. The broader question is which pairs of winning
promotion sets can occur. For example, take
`8/8/8/1N6/8/N7/1p1N4/NNN5 b - - 0 1`. Black wins by promoting on a1 to
anything except a knight, or on c1 to anything except a king. That
pair, **BRQK and NBRQ**, is absent through five White men and occurs
just twice with six identical White men.

## Coverage

The [original study](README.md) defines the static, unclocked antichess
rules and notation. Each capture square gives a subset of NBRQK.
There are 32 possibilities including the empty set, written as a dash.
File reflection interchanges the targets, so we count 32 × 33 / 2
unordered pairs, allowing equality. Counts of diagrams still include
both reflections. In examples, left always means the smaller file.

| White material | Diagrams | Pairs | Cumulative pairs |
|---|---:|---:|---:|
| [Two to four, mixed allowed](pairs.csv) | 6,908,400 | 192 | 192 |
| [Five, mixed allowed](five.csv) | 674,812,500 | 414 | 429 |
| [Six identical](six.csv) | 15,655,650 | 302 | 443 |

The first two rows exhaust those sizes. At exactly five, 237 pairs
appear for the first time while 15 seen at smaller sizes are absent.
With six identical men, 14 more appear. Their minimum is therefore
six even if mixed material is allowed. The [99 gaps through five](gaps.csv)
mark which ones these are. The remaining 85 required a further search with
six mixed White men.

* Through four White men, NQ, NBQ, NBRQ, NQK and NBQK each occur only
  opposite the full set. With five they have 25, 27, 19, 24 and 24
  distinct partners respectively. In
  `8/8/8/8/8/2K5/1p6/NNRB4 b - - 0 1` the a1 set is NQ and the c1 set
  is empty.
* By five, the empty set, N, B, K, NK and NBRQK each pair with all 32
  sets. All 136 pairs with no rook win on either square occur.
  Of the 99 missing pairs, 43 have R in exactly one set and 56 in both.
* Only two equal pairs remain absent even after checking six identical
  men. Both NBR and NRK occur on both squares with six mixed White men.

## What the board forces

Whenever White can take the promoted man, it must do so. Black then
has no men and wins irrespective of promotion type. Call such a square
**immediate**, and call one where all five types win **full**.
Two non-full sets necessarily require two unattacked squares. If the
middle square on rank one is empty, neither target can be a rook or
queen, as that man survives a capture on the opposite target and attacks
it. If the middle square is occupied, its blocker must be a knight or
bishop. In particular six rooks or six queens force two immediate wins.

[Geometry alone](geometry.rs) counts immediate squares through 16
White men without probing a table. Fix which targets must avoid capture.
Handle both targets and their middle square first. Scan the rest of the
first rank outward, then the higher ranks in order, skipping the vacated
pawn source. For each target, track four open rays with one bit each
(outward horizontal, vertical and two upward diagonals). A man on a ray
closes it, and the first man must not attack along that ray. Also remove
direct knight and king attacks. For each state, sum the empty choice and
the admissible occupied choices by material count. Inclusion-exclusion
on the protected targets gives the [three counts](geometry.csv).
This is only a necessary test for a non-full set.

| Immediate squares with five White men | Neither full | One full | Both full |
|---|---:|---:|---:|
| Neither | 113,297,488 | 2,498 | 2 |
| One | 0 | 319,175,406 | 83,958 |
| Both | 0 | 0 | 242,253,148 |

## Independent computations

For five White men, [Shakmaty and Syzygy](five.rs) fix the pawn and the
three men away from both targets, using file reflection. For each
direction only the other target's surviving White type affects the
child. Cross the two lists of five to recover all 25 assignments. After
immediate captures this takes 272,929,670 table probes. A blessed loss
counts as a loss in unclocked play.

The [Atlas checker](atlas-five.rs) starts from the 350 four-against-one
rank tables. For each surviving target and each assignment to the other
three men, it groups child values by a combinatorial rank of three
(role, square) digits and the pawn file. An immediate capture is exactly
a White loss in one ply. After a quiet White move the lone Black non-pawn
always has a move. Both programs agree on every bin, every example and
the matrix above.

For six identical White men, the [forward enumeration](six.rs) generates
all legal promotions on the mirrored half-board and probes the public
six-piece tables. A [separate Rust program](atlas-six.rs) independently
reads the homogeneous five-against-one archives for knights, bishops
and kings. It uses the board argument for rooks and queens. The checks
include the FEN and left and right answers in every nonempty row.

## Reproduce

Run the first pair of commands for the geometry, gap list and ten
certificates. The next three regenerate the Syzygy counts using the
[public table cache](../../cross-check/PROMOTIONS.md#reproduction).

~~~sh
bash bench/pawn/captures/deep.sh
bash bench/pawn/captures/ten.sh
bash bench/cross-check/fetch.sh
bash bench/cross-check/fetch.sh --promotions
bash bench/pawn/captures/deep.sh --syzygy
~~~

For the independent check, use the [five-man generator](../../five/)
and the [homogeneous generator](../../seven/). Supply the 350
four-against-one archives in one directory and the 15 homogeneous
archives in subdirectories such as `NN/NNNNNvN.i16.zst`.
The script checks all uncompressed hashes before using the ranks.

~~~sh
bash bench/pawn/captures/deep.sh --atlas build/pawn/five build/seven/data
~~~
