# A unique four-ply drawing cycle with seven rooks against a king

In unclocked antichess, a lone Black king against **one through six**
White rooks gives no draws, counting both turns. With **seven** rooks
there are exactly **80** drawn positions out of 70,818,645,888. Each
has exactly one drawing move. All reach the same cycle up to board
symmetry, in at most two plies.

Try [row 4](draws.fen), with White to move.

~~~text
2k5/8/8/4R3/7R/3R2RR/7R/7R w - - 0 1

8  . . k . . . . .
7  . . . . . . . .
6  . . . . . . . .
5  . . . . R . . .
4  . . . . . . . R
3  . . . R . . R R
2  . . . . . . . R
1  . . . . . . . R

   a b c d e f g h
~~~

The rook shuttles between d3 and f3 while the king shuttles between
c8 and b7. The only safe sequence is **d3f3 c8b7 f3d3 b7c8**, repeating.
The king is non-royal. A rook attack would compel White to take Black's
last piece on White's turn if that attack remains available.

## Two different checks

* **Completeness** depends on [the smaller ranks](../results/results.csv)
  and [the eight-man census](../large/results.csv). The [extractor](find.cpp)
  enumerates the last layer in colex order, excludes overlaps, restores
  the two file and rank orientations and recovers 24 White and 56 Black
  turns. The input hashes are [pinned](ranks.sha256).
* **Soundness of every listed draw** needs no tablebase. The
  [replayer](replay.cpp) regenerates legal moves by bitboard. Each
  listed position has a successor in the set. Every exit has a finite
  win for the opponent, checked against [one compressed stream](exit.dag.gz)
  of winning moves. This gives each side a strategy to avoid losing,
  even if the opponent deviates. The checker rejects cycles in all
  decisive exit proofs. The four-ply cycle is used only for drawing.

| Turn | Drawing moves | Losing moves | Distinct nonempty proof states | Winning choices |
|---|---:|---:|---:|---:|
| White | 24 | 1,336 | 1,210,133 | 665,927 |
| Black | 56 | 216 | 74,221 | 44,249 |

[The drawing edges](edges.csv) give eight physical cycles of period four.
32 positions are on cycles, 32 enter after one ply and 16 after two.
[Grouping by all eight rotations and reflections](classify.cpp) gives
[ten orbits](classes.csv) of size eight. In the quotient the cycle is
4 → 5 → 6 → 13 → 4. Orbit IDs name the first listed representative,
so they can differ from actual row numbers along a line. The proof
concerns diagrams with no prior history. It establishes no opening
reachability or historical priority.

## Reproduce

For table-free verification run `bash bench/seven/rare/check.sh`
from the repository root. For discovery, generate the RK family per
[the large run](../EIGHT.md), decompress the seven rank files into
build/rare/ranks and run the following on Linux.

~~~sh
r=bench/seven/rare
d=build/rare
g++ -O3 -std=c++20 -fopenmp "$r/find.cpp" -o "$d/find"
(cd "$d/ranks"; sha256sum -c ../../../bench/seven/rare/ranks.sha256)
(cd "$d"; ./find ranks >generated.dag)
cmp "$d/draws.fen" "$r/draws.fen"
gzip -dc "$r/exit.dag.gz" |cmp - "$d/generated.dag"
~~~

## Can a pawn promote into this cycle?

Yes, but Black can do better. Among the 80 draws, only two have White
to move and the Black king on rank one. Reflecting files exchanges them.
For either, replacing the king by a pawn one rank back gives a legal
straight promotion. One parent is

~~~text
7R/7R/3R2RR/7R/4R3/8/2p5/8 b - - 0 1
~~~

| Black promotion | Result for Black | Remaining plies |
|---|---|---:|
| [Knight](promotion/N.dag.gz) | Loss | 14 |
| [Bishop](promotion/B.dag.gz) | Win | 7 |
| [Rook](promotion/R.dag.gz) | Loss | 14 |
| [Queen](promotion/Q.dag.gz) | Win | 7 |
| King | Draw | Infinite under optimal unclocked play |

Thus promoting to king can reach a drawn position even though the
[seven-rooks-against-pawn table](../../pawn/EIGHT.md) has **no draws**.
Under a capture promotion there would be only six rooks left.
Distances are from the checked ranks. Replay establishes each winner
and the length of the stored strategy against longest resistance.

Use Bash 4 or newer. Run `bash bench/seven/rare/promotion/replay.sh`
alongside the draw checker. It lists the two drawn successors and checks
all four decisive strategies for the representative. With the RN, RB,
RR and RQ archives, build/seven/check and build/seven/export, regenerate
the strategies via `bash bench/seven/rare/promotion.sh`.
