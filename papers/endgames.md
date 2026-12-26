# Exact antichess endgames under a draw clock

[Antichess Lab](../README.md) · [Table generation benchmarks](architectures.md) · [Research index](README.md)

## Abstract

We computed distances to termination across **714,798,000,000 pawnless
five-piece positions** and compared them with play under a draw after
100 consecutive quiet plies. A fresh clock converts 56,285,028 decisive
positions to draws. Of these, only 48,024 fail at the first capture
deadline. A clock of **144 plies** preserves the unclocked outcome and
optimal duration of every fresh position through five pieces. A player
who insists on choosing a locally fastest move needs as many as 162
plies of allowance for the same guarantee of winning under arbitrary
tie-breaking. We also use pawnless outcomes to classify the ten promotion
captures available to a lone pawn. Every subset of winning moves occurs
with at most six opposing non-pawns.

## 1. Definitions and evidence

A position consists of a placement and the side to move. A ply is one
player's move. Captures are compulsory, kings are ordinary pieces and
there is no castling. The mover wins with no pieces or no legal moves.
In the unclocked game infinite play draws. For a clock of length *L*,
the *L*th consecutive quiet ply draws. A capture on that ply is in time
and resets the allowance. Each position starts with no prior repetition
history. Unless stated otherwise the clock starts at zero.

The [public antichess tables](https://tablebase.lichess.ovh/tables/antichess/)
and [Variant-TB](https://github.com/fairy-stockfish/variant-tb) provide
context for existing outcome coverage. We ask how long optimal play takes,
how the clock changes a strategy, and which outcomes can coexist among the
moves of a single position. The [historical survey by John Beasley](https://www.jsbeasley.co.uk/vchess/losingendlit.pdf)
records both long endings and promotion studies. We make no historical
priority claim.

We count all placements, irrespective of opening reachability. Identical
men are interchangeable. Material classes use one orientation under color
exchange. Rotated and reflected boards count separately. With five pieces,
choose five of 64 squares, select one or two for Black and assign one of
five types to each. Thus there are
**C(64,5) × (5 + 10) × 5⁵ = 357,399,000,000** placements before
including the turn.

| Complete pawnless census | Classes | Positions with turn | Longest decisive result |
|---|---:|---:|---:|
| [Three pieces](../data/pawnless-3.csv) | 75 | 31,248,000 | 47 plies, BBvK |
| [Four pieces](../data/pawnless-4.csv) | 295 | 5,731,091,520 | 148 plies, NBKvK |
| [Five pieces](../bench/five/results/results.csv) | 875 | 714,798,000,000 | 176 plies, NKKvRK |

Material names use N, B, R, Q and K for knight, bishop, rook, queen and
king, with the two sides separated by v. The [seven-piece](../bench/seven/README.md)
and [eight-piece](../bench/seven/EIGHT.md) experiments cover selected
families. For example, all 25 combinations of seven identical White men
and a lone Black man cover 1,770,466,147,200 positions with turn. Their
maximum distance is 120 plies in seven kings against one.

## 2. Computing and checking distances

For a decisive state, distance to termination (DTM) is the number of
plies remaining when the winner finishes as soon as possible against
the longest defense. A terminal has distance zero. At other states the
recurrence is as follows.

* A move to a losing child wins. Add one to the minimum distance of such
  children.
* If every move goes to a winning child, the mover loses. Add one to
  the maximum child distance.
* At convergence a remaining valid state has a drawing continuation and
  no winning move. Each player can avoid defeat indefinitely.

The [CUDA reverse search](../bench/five/graph.cu) propagates solved
positions in distance order through predecessor lists. The [alternative
sweep](../bench/five/five.cu) rereads the board index in rounds. Ranks
store signed distance plus one in magnitude. Zero denotes a draw only for
a valid index. A [CPU pass](../bench/five/README.md#index-and-verification)
regenerates legal moves with square-array rules and a second orientation
map, checks each local equation and verifies the placement totals. It
shares the initial index decoder with generation. [Per-class jobs](../bench/five/results/jobs.csv)
and [rank hashes](../bench/five/results/tables.sha256) identify the
calculation.

An independent [Rust and Syzygy audit](../bench/cross-check/README.md)
checked the outcome at all [1,750 maximum witnesses](../bench/cross-check/results.csv)
and on [their recorded lines](../bench/five/results/lines.tsv).
It covered 76,936 visits and 1,033,787 legal moves. All outcome signs
agreed, treating cursed wins and blessed losses as decisive under
unclocked play. This tests legal moves and outcomes on selected paths.
The exact distance and its maximality rely on the exhaustive rank checks.

## 3. A favorable first capture can still lead to a draw

The [fresh-clock census](../bench/endgame-study/results/five-fresh.csv)
changes the following totals, from the mover's perspective.

| Rule | Win | Draw | Loss |
|---|---:|---:|---:|
| No clock | 405,410,416,180 | 35,949,158,112 | 273,438,425,708 |
| Fresh 100-ply clock | 405,371,718,072 | 36,005,443,140 | 273,420,838,788 |

The clock can remove a winning strategy. It cannot create a win from a
draw. A class with both maxima below 100 is unaffected because optimal
play ends before the first deadline against every defense. The
[remaining classes](../bench/endgame-study/LIMITS.md) need explicit clock
analysis. Reaching a capture that preserves the unclocked win fails as a
stopping criterion. In **56,237,004** newly drawn cases the attacker can
force such a capture in time, but the defender can then use a later clock.
Among the wins that survive, 848,756 take longer, with a maximum delay
of 32 plies from reset.

### A position with four different deadlines

~~~text
7K/6K1/8/8/8/8/8/rk1N4 w - - 0 1
~~~

White has two kings and a knight against a king and a rook.
[Independent reconstruction](../bench/endgame-study/results/envelope.csv)
from four-piece capture outcomes gives a draw through *L* = 111.
At 112 White wins in 186 plies. At 134 White can achieve the unclocked
176-ply distance. Yet restricting White to moves that always minimize
unclocked DTM requires a longer clock.

| Guarantee from a fresh clock | This position | Every pawnless position through five pieces |
|---|---:|---:|
| Preserve the unclocked result | 112 | 144 |
| Also preserve the unclocked DTM | 134 | 144 |
| Win using some policy restricted to locally fastest winning moves | 152 | 152 |
| Win with every tie-break among locally fastest moves | 162 | 162 |

The last two rows apply to the winning player's choices. A defender can
sacrifice time to steer the game toward a missed capture deadline.
The attacker can then spend some of the time gained on a slower route
to an earlier capture. In the [122-ply example](../bench/endgame-study/results/diversion.csv)
at *L* = 144, the knight move g2f4 is the only choice that meets both
deadlines. It takes 50 plies to finish on that branch. The 38-ply king
move e3d3 fails the joint test.

For the global lower bound, a [four-piece win recorded by Ben Nye](https://www.jsbeasley.co.uk/vchess/losingendlit.pdf#page=19)
can require 143 quiet plies followed by a capture. A [separate queue
calculation](../bench/endgame-study/results/threshold.csv) finds 40
such NBKvK wins. A [forced capture into one of them](../bench/endgame-study/results/threshold-lifts.csv)
extends the bound to exactly five pieces. For the upper bound,
[the preservation test](../bench/endgame-study/THRESHOLDS.md) checks
every higher-rank five-piece root against both a total deadline and a
capture deadline. [Class results](../bench/endgame-study/results/preserve.csv)
isolate NKKvRK as the only material needing a clock above 144 for the
restricted policies.

### Changing only the turn

In [paired-turn data](../bench/tempo-next/summary.csv) we compare two
independent starts on each placement. Where the mover loses on either
start, the largest **shorter** DTM is 53 plies. Where the mover wins on
either start it is 94. A fresh 100-ply clock preserves all 24 placements
attaining the first record and eight of the 16 attaining the second.
The [two bishop examples](../bench/tempo-next/README.md) differ only in
whether White's bishop stands on a6 or b5. That change is enough to
turn one fresh-clock White win into a draw.

## 4. The ten outcomes of two promotion captures

Place a lone Black pawn on an interior file of rank two, with a White
non-pawn on each promotion diagonal. All other pieces are White non-pawns.
Each capture has five promotion choices. The ten resulting positions
are pawnless, so an outcome probe suffices for each move. A pattern is
the subset of moves winning for Black under unclocked play. A non-win
allows either a draw or a loss.

**All 1,024 subsets occur.** For example, in
`8/8/8/RB6/8/8/2p5/1KNK1B2 b - - 0 1`, Black wins on b1 with a bishop,
rook or king and on d1 with a knight, bishop or queen. File reflection
exchanges the two sets and preserves every outcome. There are 32 sets
on one square and 32 × 33 / 2 = 528 unordered pairs.

| Minimum White men | 2 | 3 | 4 | 5 | 6 |
|---|---:|---:|---:|---:|---:|
| [Ordered patterns](../bench/pawn/captures/ordered.csv) | 9 | 195 | 167 | 457 | 196 |
| [Neither promoted man can be taken immediately](../bench/pawn/captures/sheltered/ordered.csv) | 4 | 159 | 145 | 504 | 212 |

[Exhaustive counts through five](../bench/pawn/captures/PAIRS.md)
exclude smaller realizations. At six, witnesses suffice for the upper
bound. The [strategy verification](../bench/pawn/captures/MIXED.md)
distinguishes a forced Black win, which must terminate, from a White
safety strategy, which can allow repetitions. All 10,240 moves of the
minimum examples also passed public outcome checks.

The second row excludes a simple tactic. If White attacks the promoted
man, every legal reply captures Black's last piece, so every promotion
on that square wins. Thus all 31 × 31 patterns with a non-win on each
square already prevent this tactic. The [extra enumeration](../bench/pawn/captures/sheltered/README.md)
handles the remaining 63 patterns.

The distinction between **at most** and **exactly** six matters.
The [six-White census](../bench/pawn/captures/wdl/SIX.md) found 1,022
patterns in 48,923,906,250 diagrams. The missing pair NBR and RK is
present with three White men. Distinguishing a draw from a loss yields
12,484 ordered strings across two through six White men. The six-White
absence depends on one full enumeration using public tables. Replaying
selected examples cannot independently establish an absence. A second
complete enumeration is an important follow-up.

## 5. Reproduction

For a CPU-only entry point, replay the [record strategies](../bench/tempo-next/proofs.csv)
and [larger-material examples](../bench/seven/certs/README.md) with
Bash, gzip and a C++20 compiler from the repository root.

~~~sh
bash bench/tempo-next/verify.sh
bash bench/tempo-next/late.sh
bash bench/seven/certs/replay.sh
~~~

To reproduce the four-piece witness and the independent policy check,
use Cargo, GitHub CLI, zstd and an OpenMP-capable compiler. The
[Atlas 2 archive](../data/FOUR.md) expands to about 3.32 GiB.

~~~sh
cargo build --release --locked
gh release download atlas-v2 -R vdeturckheim/antichess-lab -p pawnless-4.tar.zst
shasum -a 256 -c data/pawnless-4.sha256
zstd -dc pawnless-4.tar.zst | tar xf -
target/release/atlas probe compact '8/8/5B2/4N3/k7/8/8/1K6 w - - 0 1'
target/release/atlas unpack compact build/policy-tables NBKvK NKKvK NKKvR RKvKK NKvRK
OMP_NUM_THREADS=8 bash bench/endgame-study/check-threshold.sh build/policy-tables
~~~

The [five-piece generation recipe](../bench/five/README.md),
[clock runs](../bench/endgame-study/LIMITS.md#reproduce) and
[promotion census](../bench/pawn/captures/wdl/SIX.md#reproduce) require
larger working storage. The following commands instead check the archived
five-piece examples and minimum promotion witnesses using a local cache
of public outcome tables. Read the [cache prerequisites](../bench/cross-check/README.md#reproduction)
and [promotion extensions](../bench/cross-check/PROMOTIONS.md#reproduction)
first. No third-party tables are bundled.

~~~sh
bash bench/cross-check/fetch.sh
bash bench/cross-check/verify.sh
bash bench/cross-check/fetch.sh --promotions
bash bench/cross-check/fetch.sh --capture-pairs
bash bench/pawn/captures/ordered.sh
~~~
