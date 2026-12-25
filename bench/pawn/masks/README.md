# All 32 sets of winning promotions

**Choose any subset of knight, bishop, rook, queen and king.** There is a
position where Black has only a pawn, must promote straight ahead, and
wins with precisely the chosen types. Three pawnless White men always
suffice. Four subsets need all three.

[All 32 minimum examples](examples.md) · [Offline interactive board](examples.html)
· [Full results](push.csv)

This is unclocked antichess. Captures are compulsory. Kings are ordinary
pieces. No pieces or no legal moves wins. An endless game draws. The
result concerns diagrams, without an opening reachability requirement.

| Minimum White men | Number of sets | Winning subsets needing exactly three |
|---:|---:|---|
| 1 | 14 | |
| 2 | 14 | |
| 3 | 4 | NQ, NBQ, BQK, NBQK |

Here Q means promoting to a queen wins. A missing letter means that
promotion loses **or draws**. In the CSV the five letters in the third
column report Black's win, draw or loss separately, in NBRQK order.
The census gives 160 distinct five-letter outcomes out of 243 conceivable
strings. Twenty first occur with one White piece, 77 with two and 63
with three. The other 83 strings are absent within this exact scope.
An [extension to four White pieces](FOUR.md) adds 25 more patterns
and includes two that occur only once up to file reflection.

For example, only queen wins here, despite the two kings being legal
after promotion to king.

~~~text
8/K7/8/8/8/8/p3N3/8 b - - 0 1
~~~

Knight, bishop and rook lose. King draws. Across all positions with
two White men, 112 have queen as the only winning promotion. With one
White man there are none.

## Proof by exhaustive enumeration

There are 61 available squares on an edge file and 60 on an interior
file, after removing the pawn's square, the forward square and either
one or two capture squares. With n White men the expected total is
(2 C(61,n) + 6 C(60,n)) × 5ⁿ. This yields 2,410, 357,000 and 34,662,500
diagrams. These are complete counts including mirror images.

The [Atlas calculation](../../../atlas/promotions.rs) iterates unordered
piece types and sorted identical pieces. It reflects files and doubles
each count. For each legal target it reads the exact distance with
White to move, using the missing-piece slots of [Atlas 2](../../../data/FOUR.md).
A negative value means a Black win. Positive winning strategies have
finite decreasing ranks. Draws come from a checked closed remainder.

The [second calculation](audit.rs) enumerates squares first on all eight
files. Shakmaty generates legal promotions and probes public Syzygy
tables independently. It treats blessed losses as losses and cursed
wins as wins under the unclocked rules. All 35,021,910 diagrams,
175,109,550 outcome lookups and 2,665 nonempty bins agreed. Each
representative FEN was probed separately as well.

## Reproduce

Unpack [Atlas 2](../../../data/FOUR.md) into compact and use the repository root.

~~~sh
cargo build --release --locked
target/release/atlas promotions compact >build-recount.csv
cmp build-recount.csv bench/pawn/masks/push.csv
bash bench/cross-check/fetch.sh
cargo run --locked --release --manifest-path bench/pawn/masks/Cargo.toml \
  --target-dir build/mask-check -- build/cross-check/tables
bash bench/pawn/masks/gallery.sh
~~~

## Scope of the contribution

Unique promotions have a long history. See [Beasley's 1996 examples,
reprinted on page 72](https://www.problemistasajedrez.com.ar/wp-content/uploads/2024/04/FINALES-y-Temas-EXTRA-133-1.pdf#page=72).
The quantitative question here is which *sets* of five choices can win,
and how little opposing material realizes each set. The classification
is a candidate research contribution. We have not established priority.
