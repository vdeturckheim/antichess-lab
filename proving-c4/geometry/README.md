# How many pieces does White need to stalemate against a lone bishop?

Assume Black has just one dark-square bishop. White has a light-square bishop, up to 16 pieces in total and at most eight pawns. Let S be the files on which White pawns are allowed, with repeats permitted. We ask for the smallest White army admitting immediate White stalemate, across **all placements** under those restrictions. We allow arbitrary stocks of promoted pieces and do not require reachability from the initial board.

**Use the first matching row.** The last column counts disjoint classes of allowed-file sets. For a lone light-square Black bishop reflect the files horizontally and exchange square colors.

| S contains | Minimum White pieces | Sets |
|---|---:|---:|
| b or g | 2 | 192 |
| both f and h | 4 | 16 |
| a, c and d | 8 | 6 |
| a, c, e and f | 12 | 1 |
| f, or both c and d | 16 | 17 |
| None of the above | Impossible through 16 | 24 |

**Use as a one-sided search bound.** If White has fewer pieces than the minimum, White cannot force a win. Black cannot take the light bishop, and capturing Black's last piece wins for Black. Thus White would have to become stalemated. Before then White cannot increase its material or add a pawn file, because a pawn capture would take the last Black piece. Promotion does not change this argument. The converse does not hold for individual positions. A possible stalemate elsewhere in the family gives no strategy to reach it.

For example, with pawns only on c and d the threshold is 16. With pawns on a, c and d it drops to eight. Some witnesses require more promotions than the initial stock allows. The exclusions remain valid under tighter inventory constraints. No priority claim is made.

## Computational proof

The [enumerator](minimum.cpp) tries increasing army sizes. It places one required light bishop, then fills each square necessary to prevent movement. A slider must have all immediate neighbors along its directions occupied by friendly pieces. The same holds for knight destinations. A king or queen can be replaced by a rook without creating a move, so rook, knight, pawn and bishop suffice. Pawns may be blocked by the single Black bishop, whose square must be dark, free of White occupants and safe from pawn captures. If the forced blockers are complete, further White units are unnecessary. All forced moves and capture rules are checked on the resulting board.

The [cross-check](check.cpp) reuses the [seven-unit study's relaxed search](../../bench/knight/OPPOSITE.md) to rule out all smaller sizes, even allowing extra pawns and ignoring pawn attacks. Separately, the bitboard move generator verifies all 232 positive witness FENs, including their material, colors, turn and pawn-file restrictions. This checks the lower and upper bounds by different methods.

Run `bash proving-c4/geometry/verify.sh` from the repository root. The [256-row table](results.csv) uses bit zero for a and bit seven for h. Zero in the minimum column means no witness through 16. Visits count recursive calls including repeats.

[Accounting for promotions](../../bench/knight/material/) rules out 17 more masks. It raises the excluded count from 24 to 41 for armies that fit the initial piece inventory.
