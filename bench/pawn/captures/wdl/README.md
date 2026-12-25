# When a non-win can be a draw

[Complete six-White census and eight further certificates](SIX.md)

[Every win set](../MIXED.md) is possible when a lone Black pawn must
promote by capturing on one of two squares. Here we distinguish **wins,
draws and losses** for all ten choices. The diagrams have no other Black
men and no White pawns. We count both file orientations and impose no
opening history. Captures are mandatory, kings are ordinary, there are
five promotion types, stalemate wins and infinite play draws.

## Through five White pieces

Across **681,720,900 diagrams** we find **5,800 ordered patterns**
out of 59,049 possible strings. In only ten diagrams can Black choose
among seven drawing moves. No diagram in this range has more.

| White men | Diagrams | Unordered patterns at this size | New ordered patterns | New patterns with no draw | Maximum drawing moves |
|---:|---:|---:|---:|---:|---:|
| 2 | 150 | 6 | 9 | 9 | 0 |
| 3 | 45,750 | 197 | 368 | 90 | 4 |
| 4 | 6,862,500 | 904 | 1,454 | 146 | 7 |
| 5 | 674,812,500 | 2,831 | 3,969 | 465 | 7 |

[Counts and one example per bin](results.csv) · [Breakdown by draw count](draws.csv)

Each side's string gives Black's results in knight, bishop, rook,
queen, king order. Left means the lower-numbered file. To obtain a
code, read L, D and W as 0, 1 and 2 in base three, with knight the
least significant digit. The two codes in a row are sorted. The
strings follow the actual board orientation. Reflecting files swaps
the strings. Each unequal pair therefore represents two distinct
ordered patterns. Of 2,938 distinct unordered patterns, 76 have equal
strings and 366 occur in just one diagram and its mirror image.

### Seven draws, two losses and one win

~~~text
7N/8/7N/8/8/8/1p6/K1N5 b - - 0 1
~~~

| Black capture | Knight | Bishop | Rook | Queen | King |
|---|---|---|---|---|---|
| b2 takes a1 | Draw | **Win** | Draw | Loss | Draw |
| b2 takes c1 | Draw | Draw | Draw | Loss | Draw |

This four-White example is unique up to reflection among diagrams at
that size with seven drawing choices. Both queen promotions lose.
The only win is to capture the non-royal king and promote to bishop.

### Verification

The [Syzygy counter](count.rs) enumerates b2, c2 and d2 and restores
file reflections. Once a pawn captures, the removed target's type
cannot affect the position. We can cross two lists of five results
to recover all 25 assignments of the target roles. If White already
attacks the promoted man, it must take Black's last piece. Cursed wins
and blessed losses count as unclocked wins and losses.

The [other counter](check.rs) uses Atlas distances. Through four it
enumerates all six pawn files. At five it reverses the captures by
surviving material and joins complementary entries by their exact
remaining pieces and squares. Both counts and every representative
agreed in all **3,938 bins**. A separate [legal-move check](witness.rs)
played all **39,380 moves** in the examples without the immediate
capture shortcut. For n White pieces the population is
6 × C(61,n−2) × 5ⁿ because the interior pawn and two targets are fixed
once its file is chosen.

## Requiring an actual loss

We also asked for every promotion outside a chosen win set to **lose**.
This is stronger than allowing draws. Through five pieces there are
710 such ordered patterns, leaving [160 unordered pairs](needed.csv)
requiring more material.

A targeted pass over six-White positions found [147 more unordered
pairs](exact.csv), accounting for 288 ordered patterns. Together this
gives a lower bound of **998 ordered patterns**, with tight minimum
material for each. The [13 remaining pairs](open.csv) are gaps in this
particular search. The [strategy file](exact.uci.gz) records moves
until the next capture boundary. With DECISIVE enabled, the independent
[C++ checker](../pair-check.cpp) forbids all cycles and rejects drawn
leaves for either player. All 1,470 promotion strategies passed, with
46,611 states summed over proofs and 14,544 distinct lookups in 159
SHA-256-verified Atlas tables.

## Reproduction

Use Rust 1.97 or newer, C++23, GNU coreutils, gzip and zstd. Use the
[public cache](../../../cross-check/PROMOTIONS.md), [Atlas 2](../../../../data/FOUR.md)
unpacked under compact and all 350 four-against-one compressed rank
files from [Atlas 5](../../../five/) under build/pawn/five.

~~~sh
r=bench/pawn/captures/wdl
bash bench/cross-check/fetch.sh
bash "$r/audit.sh" compact build/pawn/five
cargo run --release --locked --manifest-path "$r/../Cargo.toml" \
  --bin pair-witness -- "$r/results.csv"
bash "$r/replay.sh" build/pawn/five
~~~

The last command needs only C++ and local Atlas ranks. To repeat the
targeted six-White discovery, start without previous build/ternary/dec
outputs. The [second](second.csv) and [third](third.csv) candidate lists
pin the outstanding targets when each wave started. The manifest checks
all 155 additional public table names against the upstream list.

~~~sh
bash bench/cross-check/fetch.sh --promotions
bash bench/cross-check/fetch.sh --capture-pairs
bash "$r/fetch.sh"
JOBS=6 bash "$r/search.sh"
~~~

A worker's candidate is only a suggestion. The prefix generator checks
that the chosen side can force the result, and final acceptance requires
the independent replay above.
