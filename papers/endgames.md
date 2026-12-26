# Exact antichess endgames under a draw clock

[Antichess Lab](../README.md) · [Table generation benchmarks](architectures.md) · [Research index](README.md)

## Abstract

We computed distances to termination across **714,798,000,000 pawnless
five-piece positions** and compared them with play under a draw after
100 consecutive quiet plies. A fresh clock converts 56,285,028 decisive
positions to draws. Of these, only 48,024 fail at the first capture
deadline. A clock of **144 plies** preserves the unclocked outcome and
optimal duration of every fresh pawnless position through five pieces. A player
who insists on choosing a locally fastest move needs as many as 162
plies of allowance for the same guarantee of winning under arbitrary
tie-breaking. In a different family with up to eight pieces, those
thresholds fall to 76 and 96. We also classify all ten promotion captures
available to a lone pawn with two capture targets. Every subset of
winning moves occurs with at most six opposing non-pawns.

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

For a [matched timing experiment](../bench/endgame-study/RACE.md) we
computed the White-win predicate and distances for NRQKvK, starting
from four-piece inputs. On one GB10, sparse search plus the same CPU
checker took a median **0.991 s with CUDA and 2.034 s with 20 CPU
threads** over [four trials per backend](../bench/endgame-study/results/race.csv).
This measures bulk search across both turns of 914,941,440 placements.
It does not predict time to prove one opening.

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
of 32 plies from reset. Starting partway through a clock can increase
the [delay to 100 plies](../bench/endgame-study/FIVE.md).

Even when the optimal duration stays the same, the move can change.
Across fresh five-piece starts, the winner must sometimes abandon locally
fastest play in **3,091,496** positions, including all the slower wins.
In another **4,799,264**, tie-breaking alone can cost the win. For example,
at `3N3N/8/8/8/2n1k3/8/8/7N b - - 94 48`, two Black knight moves
win in ten plies without a clock. With six plies until the deadline,
c4e5 still wins in ten and c4b6 draws. The [move list](../bench/endgame-study/results/ties-choice.csv)
and [defense from clock zero](../bench/endgame-study/TIES.md) show how
this choice arises.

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

![For the NKKvRK example DTM falls by two plies at each of L = 116, 120, 126, 130 and 134. Local DTM policies first suffice at 152 and arbitrary tie-breaking at 162.](endgame-deadlines.svg)

*Figure 1. The upper curve follows the [example DTM column](../bench/endgame-study/results/envelope.csv).
The bands below show the [policy guarantees](../bench/endgame-study/THRESHOLDS.md)
for the same board. The draw region has no finite DTM.*

The last two rows apply to the winning player's choices. A defender can
sacrifice time to steer the game toward a missed capture deadline.
The attacker can then spend some of the time gained on a slower route
to an earlier capture. After [122 quiet plies](../bench/endgame-study/results/diversion.csv)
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
independent starts on each placement. For 52,805,153,032 placements
whoever moves first loses without a clock. The largest **shorter**
DTM across those pairs is 53 plies. For 113,163,574,908 placements
whoever moves first wins, with a corresponding maximum of 94.
A fresh 100-ply clock preserves all 24 [record placements](../bench/tempo-next/records.csv)
attaining the first record and eight of the 16 attaining the second.
The [two bishop examples](../bench/tempo-next/README.md) differ only in
whether White's bishop stands on a6 or b5. That change is enough to
turn one fresh-clock White win into a draw.

| White bishop | White starts, no clock | White starts, fresh 100 | Black starts, either rule |
|---|---:|---:|---:|
| a6 | White in 96 | White in 96 | Black in 94 |
| b5 | White in 146 | Draw | Black in 94 |

Keep White Ng7 and Kh1 and Black Nh3 and Kb1 fixed. With Ba6, even an
initial clock of 88 allows White to win in 96. At 89 White draws.
The [400 clock observations](../bench/tempo-next/trace.csv) include
both turns and every starting count from 0 to 99. The [clock-88 strategy](../bench/tempo-next/late.dag.gz)
checks the case in which White has just 12 plies to force a capture.

## 4. More pieces can require a shorter clock

Restrict White to one through seven copies of one non-pawn type and
Black to one non-pawn of any type. The [175 material orientations](../bench/endgame-study/homogeneous/README.md)
cover 2,012,423,779,200 positions with turn. For this family the shortest
fresh clock preserving every outcome and DTM is **76 plies**. In three
kings against one, 56 White wins draw at 75, including
`8/8/7K/8/7K/K7/8/k7 w - - 0 1`. The [upper bound](../bench/endgame-study/homogeneous/SHARP.md)
uses induction over captures. Once a favorable capture occurs, the
smaller material has a fresh clock. One must also leave enough time
to finish within the original DTM.

The worst starting material changes with the strategy constraint.
Restricting the winner to locally fastest moves takes **88** plies
with optimal tie-breaking and **96** with arbitrary ties. Both lower
bounds come from five kings against one. As more kings join, optimal
play can take longer overall while the first capture comes sooner.

| White kings against one Black king | Longest White win | Latest first capture under arbitrary fastest ties |
|---|---:|---:|
| 5 | 104 | 96 |
| 6 | 118 | 94 |
| 7 | 120 | 88 |

The two maxima in each row can come from different positions.
The [policy scan](../bench/endgame-study/homogeneous/policies.csv)
varies the first deadline. The result for a clock that resets to the
same allowance after every capture uses the smaller classes as well.

### A draw with exactly one safe move at every turn

Without a clock, one through six White rooks against a lone Black king give no draws.
With seven rooks the [eight-piece census](../bench/seven/large/results.csv)
gives **80 draws among 70,818,645,888 positions**. Consider
`2k5/8/8/4R3/7R/3R2RR/7R/7R w - - 0 1`. Six rooks remain fixed.
The [drawing edges](../bench/seven/rare/edges.csv) force this cycle.

```mermaid
flowchart LR
    A["White to move · Rd3 Kc8"] -->|d3f3| B["Black to move · Rf3 Kc8"]
    B -->|c8b7| C["White to move · Rf3 Kb7"]
    C -->|f3d3| D["Black to move · Rd3 Kb7"]
    D -->|b7c8| A
```

*Figure 2. These are [rows 4 → 5 → 37 → 35 → 4](../bench/seven/rare/classes.csv).
Every deviation loses for the player who leaves the cycle.*

Of the 80 positions, 32 lie on eight symmetry-related cycles, 32 enter
one after a ply and 16 after two. The [independent checker](../bench/seven/rare/README.md)
replays finite wins for every exit and verifies a drawing successor for
each listed board. That establishes the draws without the rank files.
Only the exhaustive scan establishes that none were missed.

An alternative way to extend the material range works for bishops.
Opposite square colors cannot interact. Two [32-square CPU counters](../bench/seven/bishops/README.md)
agree with the GPU totals through seven bishops against one and extend
the [aggregate counts](../bench/seven/bishops/totals.csv) to ten against
one. In the latter class all 8,511,848 White wins with White to move
take 20 plies. This eleven-piece result covers bishops only.

## 5. Promotions and the role of draws

These promotion studies use unclocked play. A lone Black pawn against
one through six identical White non-pawns
adds [36,293,644,800 positions](../bench/pawn/README.md). Seven identical
opponents add [265,569,922,080](../bench/pawn/EIGHT.md). With seven kings
the [longest finish](../bench/pawn/large/results.csv) takes 121 plies,
Black to move. Against seven rooks no pawn position draws. Yet in
`7R/7R/3R2RR/7R/4R3/8/2p5/8 b - - 0 1` promoting to king reaches
the draw family in Figure 2. Black can instead win by promoting to
bishop or queen. Both rook and knight lose. The [four decisive strategies](../bench/seven/rare/promotion/)
show why a drawn successor need not make the parent a draw.

Allow mixed White material and require Black to promote straight ahead.
Each of the [32 subsets of winning types](../bench/pawn/masks/README.md)
occurs with at most three White men. Four sets need three men, namely
NQ, NBQ, BQK and NBQK. Distinguishing draws from losses gives
[185 distinct five-move strings](../bench/pawn/masks/FOUR.md) through
four White men, out of 243 possible strings.

### The ten outcomes of two promotion captures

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

Of the [44,909,888,700 winning six-White diagrams](../bench/pawn/captures/wdl/choice.csv),
1,702,082,188 have just one winning move. In 2,247,952,988 both queen
promotions lose. In another 22 the better queen promotion draws. These
counts weight diagrams equally, irrespective of frequency in games.

## 6. Reproduction

For a CPU-only entry point, replay the [record strategies](../bench/tempo-next/proofs.csv)
and [larger-material examples](../bench/seven/certs/README.md) with
Bash 4 or newer, gzip and a C++20 compiler from the repository root.

~~~sh
bash bench/tempo-next/verify.sh
bash bench/tempo-next/late.sh
bash bench/seven/certs/replay.sh
bash bench/seven/rare/check.sh
bash bench/seven/rare/promotion/replay.sh
bash bench/seven/bishops/verify.sh --full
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
