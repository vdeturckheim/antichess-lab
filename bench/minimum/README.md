# How small can a proof of stalemate be?

Starting after **1.e3 e6 2.Ba6 Nxa6 3.b4 Bxb4 4.Nh3 Bxd2 5.Nxd2 g6**,
we found a complete White strategy with **23 nodes**. Exhaustive search
excludes every expanded strategy with 22 or fewer nodes. Our initial
[25-node strategy](../EXTENDED-AUDIT.md) was two nodes larger.

The result concerns expanded proof trees. Count the root and every
occurrence of a child, including terminal leaves. At White nodes store
one move, at Black nodes store all legal replies. The shortest variation
against a particular defense, minimum worst-case plies and the smallest
graph with shared subtrees are separate optimization problems.

| White | Black's compulsory reply | Effect |
|---|---|---|
| 6.Qh5 | gxh5 | Draw the g6 pawn away from the other pawns. |
| 7.g4 | hxg4 | Bring it back to the g-file. |
| 8.Rb1 | gxh3 | The pawn takes a knight and blocks h2. |
| 9.Rxb7 | Bxb7 | White must capture. Black's bishop leaves c8. |
| 10.Ba3 | Bxh1 | The earlier pawn sacrifice on g4 cleared the diagonal to h1. |
| 11.Ne4 | Bxe4 | The bishop returns to e4. |
| 12.Kf1 | Bxc2 | A non-royal king can step out while the bishop takes a pawn. |
| 13.Bb4 | Nxb4 | White offers the bishop. |
| 14.Ke2 | Nxa2 | The knight takes White's a-pawn. |
| 15.e4 | Bxe4 | The bishop returns to e4. |
| 16.Kf3 | Bxf3 | White loses the king and wins by stalemate. |

White still has pawns on f2 and h2. Black's bishop on f3 and pawn on
h3 block them, with no diagonal captures available. Every Black move
above is forced. The standalone verifier rejects a line that skips a
legal defense.

## Proof of minimality

At a winning terminal the cost is one. A losing terminal has no strategy
for the nominated player. At the attacker's turn take one plus the
minimum child cost. At the defender's turn take one plus the sum of all
child costs. A finite node budget makes every recursive subproblem smaller
even when positions recur.

Two C++ programs independently compute the bound. [tree.cpp](tree.cpp)
uses bitboards, remembers failed budgets only on a full board match, and
reserves at least three nodes per nonterminal attacking sibling. The
attacker cannot win by moving directly into a losing terminal for the
opponent since moving cannot remove the attacker's own last piece.
[check.cpp](check.cpp) uses square arrays, no cache and a one-node reserve
per sibling. It gives each child the entire remaining allowance after
reserving those siblings. A feasible choice cannot be lost by replacing
an earlier child with a cheaper solution.

Both searches relax repetition and clock restrictions. Every strategy
accepted by our stricter verifier is among these candidate trees, so
infeasibility in the relaxation proves the lower bound. A strategy
replayed under the stricter rules supplies the matching upper bound.
The square-array search counts 137 minimum trees in the relaxed model.
We replay the exported witness. This does not claim 137 independently
replayed certificates.

## Reproduce

Build the repository's CPU tools first. From the root, run

```sh
mkdir -p build/minimum
d=bench/minimum
c++ -O3 -std=c++20 "$d/tree.cpp" -o build/minimum/tree
c++ -O3 -std=c++20 "$d/check.cpp" -o build/minimum/check
build/minimum/tree 25 < "$d/study.fen"
build/minimum/check 22 < "$d/study.fen"
build/minimum/check 23 < "$d/study.fen" > build/minimum/found.json
cmp build/minimum/found.json "$d/study.json"
build/replay "$(cat "$d/study.fen")" build/minimum/found.json
```

The bitboard output lists first move, cost (zero for infeasible), calls,
cache hits and cumulative seconds. Only d1h5 fits the 25-node budget.
The square-array checker reports 0 at 22 and 23 at 23. Replay prints
`win,23`.
