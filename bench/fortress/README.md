# A bishop underpromotion saves the game

We verified **183 distinct draws** in a tactical branch of the Knight
Variation. Four are positions before White's 21st move, 30 have Black
choosing a promotion, and 149 have the new bishop on the board. These
sets include parent and child positions. We found them by investigating
timeouts. Each draw now has two independent bounds on the result.
This does not settle the opening or establish priority.

For example, try **8/8/N7/8/2B5/4PN2/P1P3p1/R1B1K3 w - - 0 21**.
White can play **21.Ne5**. Black must promote. Knight, rook, queen
and king all lose. **21...g1=B** draws. The checker covers the other
White moves too. All [positions](draws.tsv) have a legal move sequence
from the initial array, encoded as concatenated UCI. Results start at
the supplied FEN with no prior history.

## Why this is a draw

A dark-square Black bishop cannot capture a light-square White bishop.
But in antichess White could still **win by stalemate**. We therefore
proved the following finite-board lemma.

> Against a lone dark-square bishop, White cannot be stalemated with a
> light-square bishop, at most 16 White men, and pawns confined to files
> a, c and e, at most one per file. The a1 square is dark.

While Black's bishop survives, White's pawns can only advance straight
or promote. A diagonal capture removes Black's last piece and wins for
Black. All other captures reduce White material without removing the
light-square bishop. Thus the lemma excludes a White win throughout
play. This is Black's guarantee.

White's guarantee is a finite strategy reaching only light-square White
bishops against that dark-square bishop. Neither side can capture. Each
has a move forever because its bishops occupy a proper nonempty subset
of the connected graph on their color. For example, after the promotion
in **8/8/N7/8/8/1B2P3/P1P5/1RB3b1 w - - 0 22** the entire strategy is

~~~text
c1b2 g1e3 a6c5 e3c5 b2d4 c5d4 c2c3 d4c3 b1b2 c3b2 a2a3 b2a3
~~~

Every Black capture here is forced. Other examples branch. The
[proofs](proofs.tar.gz) contain 149 White escape strategies and 554
ordinary winning strategies for the promotion comparison and competing
defenses. The standalone [checker](verify.cpp) walks each initial path,
replays every defense by square-array rules and verifies the colors at
every escape leaf. It propagates the two guarantees separately, requiring
one legal choice for the guaranteeing player and every choice for the
opponent. Missing evidence leaves a bound open. The search never needs
to declare a draw from a repeated position. Draw bounds remain valid
if a move clock or repetition ends play earlier. Every decisive subtree
starts with a clock reset at promotion and passes strict replay.

## Minimum stalemate size

We extended the lemma to all 256 sets of allowed pawn files. White must
include a light-square bishop. Black has just a dark-square bishop.
Any subset of allowed files may be used. These are static diagrams,
with no reachability requirement or inventory restriction besides
the total White cap of 16. In particular some witnesses need more
promotions than an initial pawn inventory could supply.

| Minimum White men | [One pawn per file at most](catalog.csv) | [Stacking allowed](stacked.csv) |
|---:|---:|---:|
| 2 | 192 | 192 |
| 4 | 16 | 16 |
| 8 | 6 | 6 |
| 12 | 1 | 1 |
| 16 | 0 | 17 |
| Impossible through 16 | 41 | 24 |

With files a, c, e and f the minimum is 12. One witness is
`B1B1Bb2/RBRBRP2/P1P1P3/8/8/8/8/8 w - - 0 1`.
Allowing just file b instead suffices with two men, a bishop on a8
and a pawn on b7 facing the Black bishop on b8. Reflect files to swap
the bishop colors.

The [enumerator](lemma.hpp) starts at every possible light-square bishop
and fills squares that must contain blockers. An adjacent destination
of a nonpawn must contain a friend. Knight jumps work the same way.
A pawn needs a blocker directly ahead, possibly the sole Black bishop.
A queen or king in a stalemate may be replaced by a rook since every
orthogonal neighbor was already blocked. Disconnected pieces can be
discarded if no required square depends on them. This search relaxes
pawn attacks on Black, making a negative result safe. Each positive
minimum has a witness checked with the full legal move generator.

A [second implementation](audit/src/main.rs) uses propositional logic
with all six piece types, actual pawn attacks, file constraints and a
cardinality bound. It checks existence at each finite minimum and
unsatisfiability one below, or through 16 for every missing case.
Varisat's proof self-checking is enabled. All **512** rows agree.

## Reproduce

~~~sh
bash bench/fortress/verify.sh --sat
~~~

This needs C++23 and Cargo. Omit --sat for C++ alone. To repeat discovery
in a clean build tree, run `bash bench/fortress/search.sh`. The 141
[seeds](seeds.tsv) were unresolved after a short search. Two plies
and deduplication give 1,987 bishop promotions. A material-specific
[filter](immobile.cpp) passed 535. [Escape DFPN](escape.cpp) uses
two million slots and a 45-ply ceiling. The [screen](screen.csv)
records filter, allocated slots and final proof and disproof numbers.
The [ordinary trials](trials.csv) use one-based input indices. The
first two runs use the four sibling promotions in move-generator order.
The other runs use [defenses](defenses.tsv) and [a larger retry](more.tsv).
Durations are descriptive under concurrent load. No external tablebase
or solver is used to infer these draws.
