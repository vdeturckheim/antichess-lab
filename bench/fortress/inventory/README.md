# Stalemates with a promotion budget

How much does pawn stacking matter once White must respect the starting supply of pieces? **Exactly one of the 256 file sets changes its minimum**. With pawns allowed on a, c, e and f, stacking saves one man. Every set with a stalemate admits one without stacking, possibly on a different board.

White is to move, has at least one light-square bishop and can have any other men consistent with the inventory below. Black has just a dark-square bishop. As in the [unrestricted study](../README.md), a1 is dark. An allowed file may be unused. Pawns are on ranks 2 through 7. Reflect the files for the other bishop colors.

Read the first applicable row, with each file group requiring all its letters.

| Condition on allowed files | Sets | [At most one pawn per file](catalog.csv) | [Stacking permitted](stacked.csv) |
|---|---:|---:|---:|
| b or g | 192 | 2 | 2 |
| fh | 16 | 4 | 4 |
| acd | 6 | 8 | 8 |
| acef | 1 | 13 | 12 |
| Otherwise | 41 | impossible | impossible |

The entries count White men. The 17 additional sets supporting a 16-man stalemate in the [unrestricted stacking experiment](../stacked.csv) all disappear. The two-man b/g exception was already discussed in [Lichess issue 6747](https://github.com/lichess-org/lila/issues/6747).

## Why the minimum changes

Every surviving pawn and each promotion require different starting pawns. Let excess mean the positive part of a count minus its original allowance. The following sum cannot exceed eight.

~~~text
pawns + excess(knights, 2) + excess(rooks, 2) + excess(queens, 1)
      + excess(kings, 1) + excess(light bishops, 1) + excess(dark bishops, 1)
~~~

The original bishops can never change square color. An unrestricted 12-man example on acef uses four pawns, five light bishops and three rooks. That costs nine pawn origins. The lower-bound checks rule out *every* unstacked example of size 12 or smaller under this budget.

* **13, no stacking** — `KQB1Bb2/RBRBRP2/P1P1P3/8/8/8/8/8 w - - 0 1`. Four pawns, three extra light bishops and one extra rook use all eight origins.
* **12, stacking** — `RBRQBb2/P1PBRP2/2P1P3/8/8/8/8/8 w - - 0 1`. The pawn on c6 is blocked by the pawn on c7. Five pawns, one extra light bishop and one extra rook require seven origins.

These are static diagrams. The budget is necessary for legal play. It cannot establish a legal history, a forced stalemate or a draw by itself. Impossibility does transfer to actual games, provided the side, color, file and inventory hypotheses hold. For example, against a lone dark bishop the White light bishop survives. White pawns cannot change files without taking the final Black man, which wins for Black. Thus a set in the last row rules out a White win even with stacked pawns.

## Independent checks

Run `bash bench/fortress/inventory/verify.sh` from the repository root with Cargo and a C++23 compiler.

1. [Rust and Varisat](src/main.rs) encode each board square, pawn files, full movement constraints for immobility, and the seven inventory counts. Unary counters charge each excess piece to a shared budget. For each mask the solver requests a smaller board until the next bound is unsatisfiable. Varisat checks its proof steps internally.
2. [C++](verify.cpp) applies the ordinary [antichess move generator](../../../src/antichess.hpp) to every published and regenerated witness. It also proves all lower bounds by a blocker search independent of SAT. Starting at a required light bishop, each piece forces its jump destinations or first ray steps to be occupied by friends. A pawn needs a blocker ahead, possibly the lone enemy. This search relaxes pawn attacks on Black, so exclusion remains sound. Each piece uses a matching original slot when available and a pawn slot otherwise. Kings and queens share two original slots because their first steps coincide. They cannot be replaced freely by rooks under this budget. Extra disconnected pieces can be removed, since doing so only frees inventory if none of the retained pieces requires them.
3. For the lower bounds, a superset of allowed files with the same exclusion covers every subset. The C++ check reduces 256 exclusions to 11 maximal tests in each mode. It checks the closed form above for every row. Witnesses may vary between SAT runs.
