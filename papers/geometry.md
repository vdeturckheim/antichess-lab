# When the last piece can be offered and when it cannot

Two antichess tactics illustrate how a local geometric fact can support different kinds of proof. A lone central queen can guarantee an immediate win against any nonempty pawnless army if she has no capture. A bishop promotion can secure a draw in a particular family of positions, but the color of the bishop alone is insufficient. The second result also needs a proof that stalemate cannot rescue the opponent.

## A two-ply theorem for the last queen

Assume compulsory captures, ordinary kings and no prior draw claim. White has a single queen and the move. Black has at least one piece and no pawn. The queen has no capture. Exactly **d4, e4, d5 and e5** guarantee that White can move to a square attacked by Black. With only one White piece left, all legal replies then remove that piece. White wins on the next turn.

![Queen on d4 can move to f6 for a knight on h7 to capture. From c4 the queen cannot offer herself to a king on h6.](figures/queen-offer.svg)

*Figure 1. Arrows show the offer and the forced capture on the left. Orange squares on the right are the king's possible destinations. In the second position, later winning chances remain a separate question.*

**Proof.** Put the origin at the queen. Her rank, file and diagonals are clear. Choose an enemy piece minimizing the sum of its absolute offsets. By reflection and exchange of axes, write its coordinates as (x,y) with 1 ≤ y < x. From a central square x ≤ 4.

- A rook or queen can capture on (x,0). A bishop can capture on (x−y,0). Every possible intervening blocker would be closer to the origin than the chosen piece.
- A king with y = 1 reaches (x,0). For (3,2), (4,2) and (4,3), use (2,2), (3,3) and (3,3) respectively.
- For a knight, use the following targets. Centrality guarantees room for the one negative offset.

| Knight | (2,1) | (3,1) | (3,2) | (4,1) | (4,2) | (4,3) |
|---|---|---|---|---|---|---|
| Queen offer | (1,−1) | (1,0) | (2,0) | (2,0) | (3,0) | (2,2) |

Outside the four central squares, one direction extends at least five squares. Place a lone opposing king at offsets (5,2), choosing signs to fit. None of its neighbors is on a queen ray. This excludes an immediate offer without deciding the eventual game. A pawn can break even the central guarantee. Against a White queen on d4 a Black pawn on h7 attacks only g6.

The [larger census](../bench/lastman/) varies the lone piece, square and set of permitted opposing types. C++ and Rust agree on 20,160 cases and on 79,916 exceptional central-queen arrangements when pawns are allowed. These are geometric diagrams. Reachability from the opening is a separate constraint.

## A bishop promotion and two guarantees

Consider `8/8/N7/8/2B5/4PN2/P1P3p1/R1B1K3 w - - 0 21`. After 21.Ne5 Black must promote. A bishop draws. Each of the other four choices loses for Black, including promotion to a king.

```mermaid
flowchart TD
  A["21.Ne5 • Black to move"] --> B["21...g1=B"]
  A --> C["Knight, rook, queen or king"]
  C --> D["White win"]
  B --> E["Black can prevent a White win"]
  B --> F["White can prevent a Black win"]
  E --> G["Draw"]
  F --> G
```

**Black's guarantee.** The dark-square bishop cannot capture White's light-square bishop. To exclude a White win by stalemate, the [finite-board check](../bench/fortress/lemma.hpp) also requires at most 16 White men and White pawns confined to files a, c and e, at most one per file. White cannot change a pawn's file without taking Black's last piece, which would win for Black. The [independent satisfiability audit](../bench/fortress/audit/) checks the material constraints.

**White's guarantee.** A finite strategy leaves only light-square White bishops facing the dark-square Black bishop. Neither side can capture. Each side has a move because its bishops occupy a nonempty proper subset of the connected graph on their color. A path from an occupied square to an empty one must cross an occupied-to-empty edge. The resulting play cannot force a loss for White.

The [183 checked draws](../bench/fortress/draws.tsv) include 149 positions after bishop promotion, 30 before promotion and four earlier positions. These include parents and descendants. We selected the family by investigating unresolved searches. A timeout supplied no evidence for either bound. The results start from the supplied positions without prior history.

## Reproduce

From the repository root, run the queen comparisons and the draw verifier. The optional final command adds the separate SAT audit.

```bash
bash bench/lastman/run.sh
bash bench/fortress/verify.sh
bash bench/fortress/verify.sh --sat
```

See the [draw proof archive](../bench/fortress/) for all opposing choices and the [queen witnesses](../bench/lastman/limits.csv) for counterexamples. Historical priority is unknown.
