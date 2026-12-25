# A lower bound for Black proofs after one opening move

For **each of the 20 legal White first moves**, an expanded strategy
proving a Black win requires **at least 97 nodes**, if such a strategy
exists. The bound counts the Black-to-move root and all terminal leaves.
Repeated occurrences count separately. It says nothing about how many
plies the game lasts or how many distinct positions a compressed proof
must store. A smaller number of positions reported by an opening explorer
is compatible with these results.

We exhaustively tested three increasing budgets. All 120 checks
completed and returned zero, the marker for no strategy fitting the
budget. The conclusion concerns finite winning proofs under antichess
rules. A zero provides no evidence for declaring a position drawn.

| Maximum expanded nodes | Bitboard calls | Square-array calls |
|---|---:|---:|
| 64 | [87,749,534](first.csv) | [68,065,863](first-relax.csv) |
| 80 | [848,593,643](first80.csv) | [372,162,206](first80-relax.csv) |
| 96 | [3,002,957,768](first96.csv) | [1,541,828,275](first96-relax.csv) |

The [bitboard search](../minimum/tree.cpp) enumerates each Black
reply to the given root and caches unsuccessful attack bounds.
The [array search](relax.cpp) independently generates moves, explores
defenses in the opposite order, and caches both exact minima and
unsuccessful bounds. Both use the [expanded tree recurrence](MINIMA.md).
Black chooses one move and White can choose any legal defense.
A nonterminal Black position must use at least three nodes because
Black cannot shed its final piece by making a move. All compulsory
captures, including en passant, and all five promotions apply. The
relaxation ignores repetitions and the quiet clock. Impossibility
in this more permissive model implies the same lower bound with strict
draw checks.

Both programs were run on an Arm Mac. Calls include cache hits and
are specific to the respective implementation. The final bitboard
column gives elapsed seconds per root and the array column gives
elapsed microseconds. The searches ran concurrently with other
experiments. Reproduction needs the [CPU build](README.md), the
bitboard tool from [short.sh](short.sh) and a C++23 compiler.

```sh
s=bench/hard-search
mkdir -p build/hard-short
c++ -O3 -std=c++23 -mcpu=native bench/minimum/tree.cpp -o build/hard-short/tree
for cap in 64 80 96; do
  bash "$s/first.sh" "$cap"
done
```

On x86 set `ARCH_FLAGS=-march=native` and use the same option in
the compiler command. The script derives all twenty FENs from the
initial position. It compares both result columns by move and replays
any positive witness that a future run might find.
