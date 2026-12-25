# Ten winning promotions with no immediate sacrifice

Try **`8/8/8/8/8/N7/1p6/QNQN4 b - - 0 1`**. Black has only the b2 pawn.
White has five men. Neither queen on a1 and c1 can take the promoted
man on the other square because the b1 knight blocks the first rank.
None of the knights attacks either destination.

Black must capture one of the queens and can promote to any of five
piece types. **All ten moves force a Black win.** These are the exact
remaining distances *after* promotion. White defends as long as possible.

| Destination | Knight | Bishop | Rook | Queen | King |
|---|---:|---:|---:|---:|---:|
| a1 | 3 | 3 | 3 | 3 | 3 |
| c1 | 5 | 3 | 3 | 3 | 3 |

For example, the slower knight promotion permits this line.

~~~text
b2c1n a1a2 c1a2 b1d2 a2c3 d1c3
~~~

Black's new knight has to take the queen on a2. Once White moves a
knight from b1 to d2, Black offers the knight on c3. White's knight
from d1 must take it, removing Black's last man. Other White replies
are included in the proofs.

## Why five White men matter

A White attack on a promotion destination after the move makes every
promotion there win immediately. White has to take Black's last man.
Call that an **immediate win**. Here the combinations of interest are
those where neither square gives an immediate win.

* With two or three White men the number of destinations winning with
  all five pieces equals the number of immediate wins on every board.
* With four White men, 510 diagrams have two destinations winning with
  all five pieces but only one immediate win. All other diagrams have
  equal counts. One exception is
  `7B/8/8/8/8/8/1p6/N1N4N b - - 0 1`. The bishop on h8 can take on
  a1 once b2 is vacated. There is no such immediate capture on c1.
* With five White men the position above shows that **both** destinations
  can have five winning choices without any immediate win.

These minima concern static diagrams with a single Black pawn and
pawnless White material. The [capture census](README.md) verifies
all smaller outcome counts. The [geometric count](geometry.csv) is
an independent check of the immediate wins. If an immediate win exists
on a square, all five choices there must win. For two and three White
men the aggregate counts match, forcing equality board by board. For
four White men the number of diagrams with neither immediate win,
1,471,286, equals the number with neither destination winning all five
ways. Thus no diagram without an immediate win can have even one such
destination. Subtracting the 2,032,656 diagrams with two immediate wins
from the 2,033,166 with ten winning choices gives 510.

## Proofs and replay

[ten.rs](ten.rs) generates the ten legal promotions using Shakmaty.
For each it searches from depth zero through five, trying one winning
choice for Black and requiring every reply by White. A repeated board
on the current path cannot prove a finite win. The [ten certificates](ten.tsv)
store promotion, remaining distance, resulting FEN and proof tree.
A separate [C++ verifier](../../../tests/replay.cpp) replays all 1,258
nodes in the ten trees, first from the child FEN and then from the
original pawn position with the promotion included. Reproduction of
the distances also runs the failed smaller-depth searches. Neither
program needs a tablebase.

~~~sh
bash bench/pawn/captures/ten.sh
~~~

The [five-man White census](PAIRS.md) finds exactly two such diagrams
among 674,812,500 with two legal destinations. The other is the file
reflection of this one.
