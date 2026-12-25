# How much survives at exactly six White men?

The [minimum-material result](../) permits two through six White
non-pawns. Can we fix **exactly six**, still forbid an immediate
capture on either promotion square and retain all 1,024 win patterns?

[This witness set](ordered.csv) establishes a lower bound of
**1,018 ordered patterns**, or **525 of the 528 unordered pairs**.
All are unclocked static antichess diagrams. There is one Black pawn
and no other Black man. As before, a type belongs to a set if Black
can force a win by promoting to it on that square. A missing type can
be a draw or a White win.

Three pairs remain outside this collection. They have a curious
common property. Each occurs with exactly three White men, but is
absent from the complete four- and five-White censuses, even if we
allow an immediate capture. All six ordered codes are given below.

| Pair | Codes | Three-White diagrams | Example at three |
|---|---|---:|---|
| R / NBRK | 740, 151 | 4 | `7N/8/8/8/8/8/1p6/K1N5 b - - 0 1` |
| NR / NBRK | 741, 183 | 2 | `7N/8/8/8/8/8/1p6/K1K5 b - - 0 1` |
| NBR / RK | 647, 244 | 4 | `8/8/7N/8/8/8/1p6/N1K5 b - - 0 1` |

See the [small counts](../../pairs.csv) and [five-White counts](../../five.csv).
An absence from the present witness set establishes no upper bound
at six.

## Constructive evidence

* The [homogeneous census](../../six.csv) supplies 270 unordered pairs
  without a full square. Neither destination can be attacked in those
  examples. An attack would make every promotion there win.
* [Previously verified mixed examples](../../mixed.csv) add 85.
* The [additional witnesses](extra.csv) add 170, including all 32
  pairs with one or both squares full.

We sampled placements of the four men away from both capture
targets, then searched individual material inventories for missing
pairs. The scan used the opposite target's surviving role to evaluate
each direction, pruning incomplete sets that could no longer match a
desired pair. The evidence for this lower bound is the resulting
diagrams and the [strategies](extra.uci.gz). Neither random sampling
nor an exhaustive replay of the discovery process is needed to check it.

## Reproduce

The [replay script](replay.sh) rebuilds the lookup in code order,
checks the geometry and verifies that the new 170 examples cover
1,700 legal promotions. Public mode regenerates the strategy bytes
using the [same cache as the main study](../../MIXED.md#reproduce).
Both lookup checkers take a full 1,024-row grid, so the script adds
the earlier three-White examples for the six missing codes to its
temporary test input. These are excluded from the six-White CSV and
the stated lower bound.

~~~sh
bash bench/pawn/captures/sheltered/exact/replay.sh --public
~~~

For independent verification, first use the [original checks](../../MIXED.md#reproduce)
on the two earlier collections. The commands below check the additional
strategies. The first lists the required Atlas tables. The second
verifies all leaves. Our run covered 79,252 states with 657 safety
back edges and 17,107 distinct leaves in 104 verified five-piece
material tables.

~~~sh
mkdir -p build
bash bench/pawn/captures/sheltered/exact/replay.sh > build/six-materials.txt
JOBS=4 bash bench/pawn/captures/sheltered/exact/replay.sh build/pawn/five
~~~
