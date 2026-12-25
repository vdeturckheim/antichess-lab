# Counting the smallest strategies across 878 positions

The [fourth-ply survey](FOURTH.md) supplies 837 positions with White
to move and 41 parents with Black to move. Among all 878, **exactly 50**
have a winning strategy for the side to move with 64 or fewer expanded
tree nodes. We count the root and every occurrence of every child,
including terminals. At an attacking node the strategy chooses one move.
At a defending node every legal reply is required.

| Smallest possible winning tree | Positions |
|---:|---:|
| 27 | 1 |
| 29 | 9 |
| 31 | 29 |
| 33 | 1 |
| 43 | 1 |
| 46 | 2 |
| 48 | 1 |
| 50 | 2 |
| 54 | 1 |
| 56 | 2 |
| 58 | 1 |
| No win within 64 | 828 |

The unique position in this sample with a 27-node minimum is **1.c3 e5
2.Qb3 Be7**. This does not imply uniqueness of its optimal strategy.
Two Black-to-move parents met the bound, **1.h3 Nh6 2.f4** with 31 nodes
and **1.c3 e5 2.d3** with 29. The other 48 minima are White wins. A
negative at this cap says nothing about the existence of a larger proof.
These conclusions describe the sample and rules used here.

## Evidence

The finite-bounds recurrence and distinction between lower and upper
bounds follow the [earlier exact minimization experiment](../minimum/).
A finite node allowance shrinks at every recursive step. The lower bound
relaxes repetition and quiet-move claims, so any strict strategy would
also fit the relaxed model. A strategy meeting the relaxed minimum and
passing strict replay establishes equality.

1. We started with [25 cases](short.tsv), all known White wins of size
   at most 40 in the first screen plus the parent of the sole Black win
   of that size. [Bitboards](../minimum/tree.cpp) established candidate
   minima. The [uncached square-array check](../minimum/check.cpp)
   independently recovered those costs and counted relaxed strategies.
   Of 25 trees, 24 became smaller. The total fell from 859 to 765 nodes.
   See [results](short.csv) and [proofs](short.tar.gz).
2. The [remaining 853 cases](screen33.csv) yielded 15 more minima at
   bound 33. The same two algorithms agreed on every new minimum and
   we replayed the [15 witnesses](screen33.tar.gz). Strategy counts
   concern relaxed trees. We verified one witness per minimum.
3. The [remaining 838 cases](screen37.csv) failed at bound 37. To
   independently check the negative results too, [relax.cpp](relax.cpp)
   uses square-array legal moves, reversed defense order, and an exact
   position cache holding both minimum costs and failed bounds. Target
   color is part of the identity. It checked **all 878** at bound 37
   in one process, taking 285,528,204 recursive calls including witness
   extraction. [All costs](relax37.csv) agreed with the bitboard runs.
   The 40 additional emitted witnesses also passed standalone replay.

4. The [bitboard](screen45.csv) and [square-array](relax45.csv)
   reruns at 45 found one additional strategy. The minimum after **1.c3 e5
   2.c4 f5** is 43 nodes. A further increase to 55 gave six more, including
   a 48-node minimum after **1.h3 Nh6 2.h4 b5**. The [bitboard](screen55.csv)
   and [array results](relax55.csv) again agree at every position. At
   bound 55 the array checker made 4,616,105,745 calls.
   All [seven new witnesses](screen55.tar.gz) passed standalone replay.

5. At 64 we get **three additional exact minima**. Both **1.b4 c5 2.bxc5 e5**
   and **1.c3 e5 2.f3 Qe7** take 56 nodes. **1.h3 Nh6 2.f4 Nc6** takes 58.
   See [bitboards](screen64.csv), [independent array pass](relax64.csv)
   and the [three new witnesses](screen64.tar.gz). Four disjoint ranges
   of 300, 150, 250 and 178 positions took 11,626,004,779 array calls.
   The two implementations agreed in all 878 cases. In addition to the
   bitboard proofs, all 50 array witnesses passed standalone replay.

The first two stages used three concurrent CPU workers on an Arm Mac.
The third used two for bitboards and one process for the array checker.
A zero cost in a CSV means no fit at that bound. In the bitboard output,
a zero first-move cost means that particular move has no fit.

## Reproduction

After building the [CPU tools](README.md), run from the repository root.

```sh
s=bench/hard-search
# Replay the 50 published minimum strategies.
bash "$s/min-replay.sh"

# Reproduce the lower bounds, counts and upper witnesses from scratch.
bash "$s/short.sh"
bash "$s/screen33.sh"
for cap in 37 45 55;do
  bash "$s/higher.sh" "$cap"
  bash "$s/check-higher.sh" "$cap"
done
bash "$s/higher.sh" 64
bash "$s/check64.sh"
```

For the final command on x86 set `ARCH_FLAGS=-march=native`. The
uncached array search in the first two stages can take several minutes.
The scripts leave completed rows in the build directory for resumption.
