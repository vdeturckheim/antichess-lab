# How much of an antichess opening can a human memorize?

**11 of the 400 legal opening pairs** allow White to win while leaving Black exactly one legal move on every subsequent turn. Only 1.e3 permits that guarantee against two first replies. Against both 1...d5 and 1...d6, White can even use the same sequence. For Black we found no fully forced win beginning immediately after any of White’s 20 first moves.

These results measure the choices a strategy requires. We did not test recall or learning in human players. The [practice guide](../human/) gives the moves and drills. The [solution of 1.e3](https://doi.org/10.3233/ICG-170017) addresses the larger question of winning against unrestricted opposition.

## What counts as a script?

![Matrix of 20 White openings and the five Black replies that admit scripts. Only the e3 column has two wins.](figures/scripts.svg)

*Figure 1. Each check is a legal first-move pair with at least one successful script. The other 15 rows are empty and omitted. [All 400 cases](../human/white.csv).*

After a given opening pair, try each legal White move. If the game continues and Black has two legal moves, discard the branch, even if both moves lose. With one legal move, play it and continue. The terminal test includes stalemate. The [enumerator](../human/forced.cpp) uses both a bitboard and a square-array generator. All qualifying replies were captures, so material decreased at each step. The search exhausted the tree on the 389 negative cases and stopped at a witness on each positive one. These negative results exclude only this narrow form of play.

We also reversed the roles. Black now chooses after White's first move and must force each subsequent White reply. The [20 searches](../human/forced.csv) visited 265 prefixes. The longest forced sequences kept White without a choice for five moves after 1.d3 or 1.e4. The limit after 1.c4 was two. None won the game within the constraint.

## One sequence, two defenses

The [paired search](../human/paired.cpp) keeps two positions in memory and insists that White's move and Black's sole reply match on both boards. After 1.e3 d5 or 1.e3 d6 the same c8 bishop can take the queen on g4 and then the king on d1. The difference between the two Black pawns never changes the required moves.

```text
 2.Qg4 Bxg4    3.Kd1 Bxd1    4.a4 Bxc2     5.Na3 Bxa4
 6.b3 Bxb3     7.Nc2 Bxc2    8.Rxa7 Rxa7   9.Bd3 Bxd3
10.Ne2 Bxe2   11.Rf1 Bxf1   12.f3 Bxg2    13.d3 Bxf3
14.Ba3 Rxa3   15.h3 Rxd3    16.h4 Rxe3    17.h5 Bxh5
```

White loses all 16 pieces in 16 captures, the minimum for complete removal. Of [29 shared scripts](../human/scripts.csv) achieving that bound, 25 require 14 White decisions and four require 15. Forced White moves cost no decisions. Complete removal is only one way to win. After 1.Na3 c5, for example, [a shorter script](../human/README.md#how-often-can-white-use-a-completely-forced-script) leaves White's a2 pawn blocked by a Black pawn on a3. White wins by stalemate.

## For Black, count decisions across the whole strategy

Against 1.d4, 1.d3 and 1.e4, we varied the solver's move order over 4,096 seeds per opening. We counted each distinct board, player, en passant square and chosen move once, omitting turns with no choice. A repeated position with the same answer needs only one practice card. A separate measure counts decisions along the most demanding single game.

| Response | Practice cards | Maximum decisions in one game | Tree nodes |
|---|---:|---:|---:|
| 1.d4 e5 | 30 | 13 | 209 |
| 1.d3 g5 | 97 | 16 | 594 |
| 1.e4 b5 | 99 | 15 | 238 |

The baseline against 1.d4 used 50 cards in 208 nodes. Trading one extra node for 20 fewer decisions cut the card count by 40%. That makes **1.d4 e5** a practical starting point among the [seven measured responses](../human/ranking.csv). Other move orders or strategies may improve those counts. The opponent chooses the first move, so this ranking does not supply a complete Black repertoire.

## Reproduce

From the repository root with Bash, C++23 and gzip, run the following. The first two commands independently replay the 11 witnesses and the common script against both defenses.

```bash
set -o pipefail
bash human/all.sh
bash human/pair.sh
bash human/scripts.sh | diff -u human/scripts.csv -
bash human/rank.sh | diff -u human/ranking.csv -
```

The [seed search](../human/portfolio.sh) is separate from checking the [stored strategies](../human/proofs/). Its exact shuffle order may vary across C++ libraries.
