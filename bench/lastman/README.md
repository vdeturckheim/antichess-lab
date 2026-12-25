# Where should you leave your last queen?

**Keep it on d4, e4, d5 or e5 if you can leave its lines empty.** If the opponent has at least one piece, no pawns, and you have only that queen on move with no compulsory capture, you can force them to take it on their next turn. These are exactly the four squares with this guarantee.

For example, leave White Qd4 against Black Nh7. White can play **1.Qf6 Nxf6** and wins by having no pieces. Move the queen one file to c4 and replace the knight by a king on h6. The king cannot take the queen on any square she can reach now. That says nothing about later moves.

We use compulsory capture, ordinary kings and no prior draw claim. An immediate offer means a legal move leaving at least one capture of the last piece. Because it is your last piece, every legal reply then takes it. The question concerns a single two-ply tactic. Historical priority is unknown.

## A proof that fits on a board

Put the origin at your queen. The rank, file and both diagonals through her are empty because she has no capture. Every other piece has absolute offsets which, after swapping axes and reflecting signs, satisfy **1 ≤ y < x**.

* Choose an enemy piece minimizing x + y. If it is a rook or queen, offer at (x,0). For a bishop use (x−y,0). A blocker on the indicated capture path would be closer to the origin, contradicting minimality.
* For a central queen, x is at most four. A king at y = 1 can take at (x,0). If y ≥ 2 the offsets are (3,2), (4,2) or (4,3). The king can reach (2,2), (3,3) or (3,3), respectively.
* A knight jumps to one of the following targets. Undo the initial reflections and axis swap to play the move.

| Knight | (2,1) | (3,1) | (3,2) | (4,1) | (4,2) | (4,3) |
|---|---|---|---|---|---|---|
| Offer | (1,−1) | (1,0) | (2,0) | (2,0) | (3,0) | (2,2) |

The one negative coordinate is safe because the queen is central. Outside the four central squares one direction extends at least five squares. Put a lone opposing king at offsets (5,2), choosing signs that fit. It attacks none of the queen's lines. This also proves that on a 9×9 board only the center works and on square boards of side ten or more no square works. With only enemy bishops, rooks or queens the first argument works from **any** square.

## What changes with pawns?

White Qd4 versus Black Ph7 already breaks the guarantee. Black attacks g6, outside the queen's lines. But there are strong exceptions to the exception.

**Even with pawns**, a quiet central last queen always has an immediate offer if the opponent has any knight, king or queen, at least two rooks, or at least eleven men from an ordinary starting inventory. The same rule applies with colors reversed by rotating the board.

Here is the full list of sites where Black could stand if White has no immediate offer from d4. Empty sites are allowed. Some combinations still give White a win in two plies because the necessary blockers are missing.

| Possible Black occupant | Squares |
|---|---|
| Pawn only | b3 f3 h3 a6 g6 h6 b7 f7 |
| Pawn or bishop | a2 g2 h7 |
| Bishop only | h1 a8 g8 |
| Rook only | h2 |

[All four site lists](sites.csv) use a1 = 0, b1 = 1, a2 = 8. To see the eleven-man threshold, at most one rook can survive. All surviving bishop sites for each queen square are on a single color complex, so at most one bishop can come from the original bishops. Other bishops and remaining pawns together use at most eight original pawns. This gives at most ten men.

| White queen | Configurations without an immediate offer | Passing bishop and pawn inventory | Largest passing force |
|---|---:|---:|---:|
| d4 or e4, each | 21,599 | 16,828 | 10 |
| d5 or e5, each | 18,359 | 14,367 | 10 |

Inventory means number of pawns plus bishops in excess of one per color complex ≤ 8. It is a necessary filter. We make no claim that every passing diagram can arise from game play. [Counts by material and examples](counts.csv)

## Why the enumeration is exhaustive

Start with every site except the queen and her move destinations occupied by hypothetical blockers. A site must be empty if every allowed occupant attacks a destination even with all these blockers. Removing a blocker can only open more attacks on the empty destinations. Repeat to stability. Every possible diagram avoiding the tactic lies inside the surviving sites. Conversely, filling all surviving sites with any type that passed its final test realizes the maximum occupancy in the unrestricted diagram model. A zero maximum rules out any nonempty counterexample.

The same argument works for every lone White non-pawn. The [20,160 cases](limits.csv) cover five types, 64 squares and every nonempty subset of six allowed opposing types. Black pawns may occupy ranks two through seven. Witness strings use uppercase letters for Black and omit the lone White piece. An empty witness means no counterexample.

[C++](envelope.cpp) deletes sites in batches. [Rust](check.rs) uses shakmaty attacks, deletes sites one at a time and tests 215,028 legal moves on maximal witnesses. For central queens both implementations independently enumerate every subset and allowed type assignment, excluding an empty opponent. C++ uses attack geometry and Rust plays moves and generates actual replies. They agree byte for byte on all 79,916 exceptions across four squares. The diagram test disables material count limits only. No tablebase is involved.

Run from the repository root with C++23 and Rust 1.97.

```sh
bash bench/lastman/run.sh
```
