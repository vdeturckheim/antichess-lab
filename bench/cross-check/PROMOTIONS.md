# Which promotions win for Black?

Black has one pawn on the second rank. White has identical non-pawns.
A **winning mask** lists every piece type to which Black can promote
and force a win, in NBRQK order. A dash means none. If the pawn can
capture in two directions, a type qualifies if either destination
wins. A White win and a draw both refute a Black win. All results
here use unclocked play.

## Results

All **1,092 witness masks** across 30 material classes matched. The
[per-move audit](promotions.csv) covers 5,470 legal promotions. Two
witnesses each offered ten choices, the rest five. Of these moves,
4,705 used direct Syzygy probes, 25 removed White's last man, 708
were resolved by bounded search and 32 needed a strategy prefix.
The prefixes covered 587,382 states counted separately per proof.
Four establish a Black win and 28 establish White safety. No choice
was left open. Syzygy labels in the last column refer to White after
the move. Other labels explicitly name the side.

[Recounting the full populations](population.csv) gave exact agreement
on **722,656,100** positions in 944 nonempty bins. This comprises
244,644,740 pushes and 478,011,360 capture positions. The single
low-priority CPU enumeration took about 676 seconds on the local Mac
under concurrent load. These are independently recomputed counts.
For Black pushes against six White men we checked witnesses only.

Four White kings suffice for all 32 push masks. The rarest, BRK,
has just two occurrences. In `8/8/8/K7/8/K7/1K1p4/1K6 b - - 0 1`,
bishop, rook and king win. Queen and knight lose. To obtain the same
mask by capture, add a White king on d1 and shift the pawn to e2.
Black must capture on d1, reaching the very same five resulting boards.
For mixed White types see the [separate minimum study](../pawn/masks/).

## What is known about promotion choice?

John Beasley studied positions with a unique winning or drawing
promotion in *diagrammes* 119 (1996), pp. 2917–2919. His first page
[reprinted in *Finales y Temas*, Extra 133, p. 2811](https://www.problemistasajedrez.com.ar/wp-content/uploads/2024/04/FINALES-y-Temas-EXTRA-133-1.pdf#page=72)
already gives four examples with a lone pawn against one piece. His
[literature survey, 1996 entry](https://www.jsbeasley.co.uk/vchess/losingendlit.pdf#page=13)
also identifies a queen-only win with opposing pawns. His 1930 entry
for [Sunyer's three knights against a pawn](https://www.jsbeasley.co.uk/vchess/losingendlit.pdf#page=3)
analyzes five losing choices for the promoting side.

We checked the four two-man diagrams with present-day Syzygy. After
swapping colors and reflecting ranks, the single winning promotion for
Black matches each published result. Every alternative loses in all four
examples. The verifier repeats these 20 probes separately from the census.

| Diagram | White man | Black pawn | Only winning promotion |
|---|---|---|---|
| 1 | Rc3 | a2 | Bishop |
| 2 | Kc3 | a2 | Rook |
| 3 | Nc4 | e2 | Knight |
| 4 | Nd8 | e2 | King |

**Two queen-only cases.** Among three identical knights or three
identical bishops against the pawn, each material has exactly two
queen-only pushes, related by file reflection. Their other outcomes
illustrate how much a winning mask leaves unspecified.

* `5N2/6N1/5N2/8/8/8/2p5/8 b - - 0 1` — Black wins with a queen,
  loses with a rook and draws with a knight, bishop or king.
* `8/8/8/2B5/1B6/2B5/2p5/8 b - - 0 1` — Black wins with a queen
  and loses with every other piece.

[Allumwandlung in ordinary studies](https://sites.google.com/site/ozproblems/walkabout/walkabout2022/aug16)
asks for all four orthodox promotion types within a composition's
solution. Antichess adds a fifth choice, king. Our question ranges over
many diagrams and asks which of the 32 possible winning subsets occur
at a single decision. Even a position where all five win need not
display any thematic play. A forced immediate capture can suffice.

The literature check of 25 December 2026 covered the cited sources,
searches for losing chess, suicide chess and antichess promotion subsets,
and Allumwandlung, Schlagschach and à qui perd gagne terminology. We
found precedent for unique promotions, underpromotions and cases
where no choice wins. We did not locate a census of all 32 subsets by
material in those sources. This is a limited review and establishes no
priority. The [public Syzygy files](README.md) already encode outcomes
from which the smaller cases can be recovered.

## Independent witness checks

[The verifier](promotions.rs) reads one [witness position](../pawn/results/promotions.csv)
per nonempty material, move kind and winning mask. It uses Shakmaty
to check the side, material, move kind and promotion choices, including
king promotions. Three forms of evidence cover progressively larger
pawnless positions after the promotion.

1. A capture removing White's last man wins for White. For other
   children with at most six men, read the [public Syzygy files](README.md).
   The child is White to move. Only `Loss` and `BlessedLoss` for White
   count as Black wins.
2. At seven men use finite minimax, with quiet-ply budgets 3, 5, 7, 9
   and 11, followed by compulsory captures. Each attempt caches up to
   250,000 entries before declining new work. Cache keys include the
   depth, turn and both exact occupancies. The two piece types are
   fixed per search. A work limit leaves the result unknown. A White
   capture removes Black's only piece. A Black capture leads to a
   six-man probe.
3. For the harder cases [C++](prefix.cpp) reads the project's seven-man
   signed ranks to choose moves, stopping at the first forced capture or
   terminal position. The resulting [strategy prefixes](promotions.tar.gz)
   are checked by [independent Rust replay](prefix.rs) using Shakmaty
   and public Syzygy. The check has no access to our rank files.

Each prefix begins with `safe` for a White strategy preventing a Black
win, or `black` for a forced Black win. Read a single UCI choice on
that player's turn. On the opponent's turn replay **all** legal moves,
ordered by origin then destination with a1 numbered zero. Visit depth
first, reading no input for captures, terminals or previously visited
positions. At a Black capture node test whether **any** capture wins.
Missing, illegal or trailing choices fail verification.

On an edge returning to an active state, a `black` proof fails. For
`safe`, White can repeat its fixed choice on every visit. Every Black
reply has to stay inside the strategy or escape to a checked leaf
denying a Black win. Thus every finite play is safe and infinite play
also prevents a Black win. This proves only the required bound. A cycle
alone gives no draw verdict.

## Independent population recount

[The counter](count.rs) checks the entire distribution of winning masks
for pushes with one to five White men and captures with one to six.
It checks every rank-two position admitting a promotion in those strata.
Black pawns without a legal promotion are outside the distribution.
For the remaining pushes the witness checks and the [original exhaustive
audit](../pawn/audit.hpp) are separate sources of evidence.

* Through four White men, enumerate every square combination for all
  eight pawn files. Regenerate the legal moves and probe each child.
* For the larger cases, reverse the last move. Fix four or five
  surviving White men, a promotion square and no pawn. Probe all five
  possible Black pieces once. If White must capture Black's last man,
  all five win for Black immediately.
* Reinsert the pawn on a free square straight behind or diagonally
  behind the promoted piece. For a push, neither diagonal may have
  a White target. For a capture, restore a White man on the promotion
  square. If another capture is possible, also evaluate that destination
  and take the union of both masks. Count this predecessor only from
  the lower destination file.
* Restrict the reverse pass to pawn files a through d and double by
  reflection. As a check, four-man White pushes are computed both
  forward and backward. The full 32-bin distributions must agree.

The checker compares the complete set of nonempty bins and counts.
An absent bin represents zero. As a further check for each material,
let `n` be White's count and `d` the number of diagonals from the pawn.
For a fixed pawn file there are `C(62−d,n)` legal pushes and
`C(63,n)−C(63−d,n)` positions with captures.

## Reproduction

Use the [base prerequisites](README.md#reproduction) plus tar and gzip.
The additional fetch uses the [six-piece checksum list](https://tablebase.lichess.ovh/tables/antichess/6-pawnless/6-pawnless.stbw.md5)
to select exactly 25 public files, 19,654,672 bytes. Files stay in the
ignored build directory. Rerunning these commands uses the local cache.

~~~sh
bash bench/cross-check/fetch.sh
bash bench/cross-check/fetch.sh --promotions
bash bench/cross-check/verify.sh --promotions
bash bench/cross-check/verify.sh --population
~~~

The witness run writes `build/cross-check/promotions.tsv` listing the
material pair, prefix filename and exact post-promotion FEN for every
case that needed a strategy. To regenerate a prefix from decompressed
[rank tables](../seven/README.md), compile the exporter and pass it
the corresponding family directory and quoted FEN.

~~~sh
c++ -O3 -std=c++23 bench/cross-check/prefix.cpp -o build/cross-check/prefix
build/cross-check/prefix build/seven/data/NK \
  '2NNNNNN/8/8/8/8/8/8/3k4 w - - 0 2' > build/cross-check/sample.uci
~~~

## Eight-man extension

For [seven identical White men against the pawn](../pawn/large/promotions.csv),
the [independent audit](large.csv) confirms all **148 capture witnesses**.
The two diagrams offering two destinations are included. The 750 legal
capture promotions lead to seven-man states. Bounded search settles 708
moves. The remaining 42 use [strategy prefixes](large.tar.gz) with
1,094,209 states counted separately per proof. Seven prefixes prove a
Black win and 35 prove White safety. Every nonterminal capture boundary
is checked against the public six-piece tables.

All **148 push witnesses** also passed. Five have an immediate compulsory
White capture for every promotion type. For the other 143 diagrams,
the C++ exporter follows rank files through a second material layer.
The Rust replay allows a Black capture from eight to seven and follows
the certificate until a terminal result or a capture into public
six-piece coverage. Of 715 such promotions, Black wins 343 and White
can avoid losing in 372. This tests specific examples and aggregate
population totals, without independently recounting each bin.

Overall, all 296 masks and 1,490 moves passed. The 757 prefix files
cover 5,609,224 states summed over proofs. The 442,302 returns to
active states occur only in White non-loss strategies, where an infinite
line suffices. Black win proofs must be acyclic. The zero direct Syzygy
count printed by the program excludes probes at the capture boundaries.

Using the same cached public files as above, run the following.

~~~sh
bash bench/cross-check/verify.sh --large
~~~

The command also writes build/cross-check/large.tsv. To regenerate
the push proofs, keep the compressed [eight-man ranks](../seven/EIGHT.md)
and the lower layers on the workers. On each worker, copy the TSV into
the same relative path and pass the available two-letter material pairs
to `bash bench/cross-check/push.sh RN RB RR RQ RK`, adjusting the list
for that worker. Use fresh build/push directories. Collect the 715
files from build/push/proofs across all 25 pairs. On the verification
host, run `bash bench/cross-check/archive-push.sh` and repeat the
verification command. This retains the 42 earlier capture strategies.
