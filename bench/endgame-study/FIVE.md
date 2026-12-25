# Sacrificing a king before the clock expires

## A hundred extra plies

White to move in **`5Q2/8/8/8/8/2R5/3N1K2/k7 w - - 98 1`**.
Black has only the king on a1. White can make one more safe quiet move.

| Choice | Without a clock | With this clock |
|---|---:|---:|
| d2b3 | White wins in 10 | Draw |
| d2b1 | White wins in 110 | White wins in 110 |

Only d2b3 attains the shortest unclocked win. Only **d2b1** wins with
the clock. The knight offer forces a1b1 on the last available turn and
resets the clock. The resulting RQKvK position still takes 108 plies
to win. The [CPU check](hundred.csv) evaluates every legal first move.
It excludes wins within nine plies, finds the only win within ten, then
solves the clocked problem independently with a four-piece cutoff.

### All seven diagrams for this material

In NRQKvK the 100-ply loss of speed occurs only for a White win with
White to move at clocks 93 through 98. The [complete list](peaks.csv)
has **seven diagrams up to rotation and reflection**. Each occurs at
two clocks, always with eight orientations, giving 112 diagram and clock
pairs. The black king stands in the corner in six of the seven diagrams.

**Each diagram has just one winning first move.** The same sacrifice
ends all 26 [optimal continuations](extrema.csv) to the first capture
in the listed orientations. White offers a knight on b1. Black must
take it, leaving a win in 108 plies. The two longest examples require
a queen maneuver first. The CPU puzzle checker confirms these lines
with an independent square-array search.

| Clocks | Diagrams up to symmetry | Unclocked | Clocked |
|---|---:|---:|---:|
| 97 and 98 | 4 | 10 | 110 |
| 95 and 96 | 1 | 12 | 112 |
| 93 and 94 | 2 | 14 | 114 |

The five-piece sweep identifies the clocks that can reach the maximum.
[A separate CPU enumeration](peaks.cpp) reconstructs all the examples
at those clocks from four small Atlas 2 tables. White cannot take
Black's only piece without losing. Therefore every winning line reaches
its first capture on Black's turn and the clock allowances come in pairs.
The four possible remaining materials have the same fresh-clock and
unclocked distances for all White wins.

For each placement the CPU computes the best time to win with one, two,
then three Black turns to reach that first capture. A Black capture
ends the search with a four-piece lookup. If Black has no capture, every
legal move must leave White winning with one fewer Black turn available.
White needs one winning continuation. The winning counts and maxima
match the five-piece solver at each horizon.

The largest continuation in those four tables is 110 plies. Three Black
turns allow at most six plies before a capture. A gap of 100 therefore
requires an unclocked win in at most 16. After Black's first capture,
Black must take three more pieces, requiring at least six more plies.
Thus every unclocked win relevant to the test has a first capture
within ten plies. Two additional rounds recover those optimal distances
and exclude any larger gaps in this search.

## One winning move among 23

White to move in **`8/8/8/8/7B/3K4/6N1/k2K4 w - - 96 1`**. White
has two kings, a bishop and a knight. Black has a king. All kings are
ordinary pieces. Four more consecutive quiet plies would draw the game.

**d3c4 is the only win. It takes 108 plies.** Seventeen alternatives draw
and five lose. Without the clock, White could force a win in just 14
plies. Playing d3c4 on an unclocked board takes 30 plies with best play.

The [independent CPU replay](puzzle.csv) gives all legal first moves and
a strategy through the first capture.

| Black reply | White continuation | Mandatory capture | Additional plies after capture |
|---|---|---|---:|
| a1b1 | d1c2 | b1c2 | 6 |
| a1b2 | d1c2 | b2c2 | 6 |
| a1a2 | c4b3 | a2b3 | 104 |

Black can force the third line. White's second move offers a king, and
the mandatory capture resets the clock on the last available turn. The
four-piece continuation then outlasts a full 100-ply interval, requiring
another reset. This example assumes no earlier repetitions. As in the
[clock model](README.md#model), we impose no reachability filter on a
diagram and clock pair.

## A first capture can conceal a draw

In **`8/6N1/8/8/8/8/5B2/kK1K4 b - - 0 1`**, Black has one legal move,
a1b1. The clock resets immediately. Black loses in 121 plies without the
clock, but can draw with it. An evaluation that only asks if the winner
can reach one capture safely would miss that defense.

Across the full NBKKvK class, the clock converts **5,223,568** decisive
positions to draws from a fresh clock. Every one passes the first-capture
test. The affected cases comprise 2,860,192 wins for White on move and
2,363,376 losses for Black on move. Of the decisive positions remaining,
344 take longer to win, 432 require departing from locally fastest play
and 2,224 depend on how ties are broken. The 344 are a subset of the 432.
The maximum fresh-clock delay is four plies. Across all 100 clocks in
this class the maximum is 94 plies, as illustrated above.

## Verify without a five-piece table or GPU

[The CPU program](puzzle.cpp) solves the unclocked puzzle twice with
bounds of 13 and 14 plies. It enumerates legal moves using the square-array
generator and consults Atlas 2 only after the first capture. For the
clocked puzzle it searches all five-piece choices up to the first reset
or draw, then solves any potentially late four-piece wins recursively.
It uses the unclocked lower bound to skip safe positions and prune slower
alternatives, memoizing the position and quiet allowance. It checks the
examples without running any GPU code or reading five-piece results.

Download [Atlas 2](https://github.com/vdeturckheim/antichess-lab/releases/tag/atlas-v2)
into a clean repository root and run the following commands with Cargo,
a C++20 compiler and zstd. The last command also reconstructs the seven diagrams and checks the
RQKvK witnesses from the [four-piece study](README.md).

```sh
gh release download atlas-v2 -R vdeturckheim/antichess-lab -p pawnless-4.tar.zst
shasum -a 256 -c data/pawnless-4.sha256
zstd -dc pawnless-4.tar.zst | tar xf -
cargo build --release --locked
target/release/atlas unpack compact build/puzzle-tables BKKvK NBKvK NKKvK RQKvK NRQvK NRKvK NQKvK
bash bench/endgame-study/check-puzzles.sh build/puzzle-tables
```

In `puzzle.csv` the final column counts plies starting just before the
last move in that row. Positive means the player making that move wins.
Negative means that player loses. Zero is a draw. The first-move rows
use clock 96, except for the separate forced-capture example at clock 0.

## Twenty five-piece classes at all 100 clocks

We added a knight, bishop, rook, queen or king of either color to NBKvK
and RQKvK. These four-piece classes had the most lost wins and the most
forced departures from shortest play respectively. All twenty classes
use the same counting convention as the [four-piece census](README.md).

With a fresh clock, **all 56,224,644 newly drawn positions** in these
classes would escape a test that switches off the clock permanently after
the first capture. Every such position belongs to a class containing
NBKvK. The maximum fresh-clock delay of 30 plies occurs in NBBKvK.
In four-piece antichess we saw no fresh-clock delay in any material class.

| Clock | Newly drawn | Hidden behind a reset | Slower | Must deviate | Tie-sensitive | Max delay |
|---:|---:|---:|---:|---:|---:|---:|
| 0 | 56,224,644 | 56,224,644 | 52,096 | 431,056 | 320,904 | 30 |
| 25 | 56,228,988 | 56,228,252 | 133,528 | 1,647,600 | 9,575,872 | 30 |
| 50 | 57,173,548 | 56,313,828 | 19,450,128 | 54,729,744 | 34,530,340 | 44 |
| 75 | 91,270,664 | 56,742,360 | 317,731,544 | 472,093,288 | 60,839,092 | 82 |
| 95 | 663,036,212 | 52,125,564 | 294,221,180 | 307,753,304 | 32,278,108 | 100 |
| 98 | 994,110,952 | 44,660,480 | 203,182,732 | 203,514,748 | 23,932,328 | 100 |
| 99 | 11,914,657,180 | 20,425,892 | 0 | 176,680 | 53,792 | 0 |

Each row starts from 25,728,337,284 decisive positions. The hidden
column is a subset of newly drawn and slower is a subset of must deviate.
At clock 99 the next quiet move draws. Even then, after a mandatory capture,
the eventual winner may need to depart from locally fastest play.

See the [class summary](results/five-summary.csv), [clock rows](results/five-clocks.csv.gz),
[first moves in 58 examples](results/five-decisions.csv.gz), [unclocked
extrema](results/five-unclocked.csv) and [rank hashes](results/five-raw.sha256).
The `drawn` column in the class summary counts newly drawn positions only.

The sum of the twenty GB10 [clock runs](results/five-runtime.csv) was
616.35 s, including 221.35 s for GPU layers with transfers and 274.98 s
for CPU layer checks with aggregation. Read `cumulative_s` from the second
pass for each class. The first pass is included. [Generating and verifying
the unclocked tables](results/five-generation.csv) was separate. The
verification benchmark uses precomputed CPU edges while the GPU generates
moves on demand. These timings cannot establish which processor is faster
at finding an opening proof.

## GPU census method

Start with unclocked ranks from the [reverse-graph solver](../five/graph.cu).
The [clock solver](five-clock.cu) runs two passes on the same index space.

1. Solve all captured subsets for each clock. Since the next capture
   leaves at most three pieces, its continuation can use unclocked ranks.
   Retain the fresh-clock results.
2. Solve the full five-piece placements for all 100 clocks. Quiet edges
   go to the layer with one less quiet ply. Capture edges use the stored
   fresh-clock subset results, including draws and policy flags.

Both passes use signed outcomes and minimize or maximize time as described
in the [four-piece study](README.md#model). The GPU also propagates a
boolean asking if the original winner can force a win assuming the clock
is switched off permanently after the first capture. A difference from
the true outcome is a draw hidden behind a reset.

The CPU checks each unclocked Bellman equation and all decisive clocked
values against a separate square-array graph. The encoders share the
initial index decoder and raw table. The CPU checks residual diagonal
reflections, and for positions with a captured anchor both a reflection
and a transpose. Those two transformations generate all eight board
symmetries. The triangular index retains both orientations when the
anchor lies on the diagonal. Each such row contributes four placements,
and each off-diagonal row contributes eight. The totals must agree with
the number of non-overlapping assignments of interchangeable pieces.

For NBKKvK the synchronous GPU generator and the reverse graph produced
identical 785,427,500-byte rank files. The SHA-256 check is part of the
driver. The clock results agreed for all 400 rows across both runs.

## Run the experiments

Run from the project root on a GB10 with a CUDA 13 toolkit, C++20, OpenMP,
Rust, roughly 95 GiB of free unified memory and 18 GB disk space for the
full set. Override `FIVE_CLOCK_DIR`, `ARCH`, `NVCC` or `OMP_NUM_THREADS`
if necessary. Use a new output directory when changing source revisions.

```sh
src=bench/endgame-study
d=build/clock-five
bash "$src/run-five.sh" NBKKvK
rustc --edition=2021 -O "$src/five-report.rs" -o "$d/report"
"$d/report" "$d/unclocked.csv" "$d/clocks.csv" "$d/decisions.csv"
# Omit the material argument for all twenty classes.
bash "$src/run-five.sh"
bash "$src/export.sh" five "$d" build/clock-results
diff "$src/results/five-summary.csv" build/clock-results/five-summary.csv
```

The driver checkpoints each class. The optional slow independent
generation check takes the following form.

```sh
bash bench/five/build.sh five
build/five/five NBKKvK build/slow.i16
cmp build/slow.i16 build/clock-five/ranks/NBKKvK.i16
```
