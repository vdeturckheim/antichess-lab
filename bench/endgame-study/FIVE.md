# Sacrificing a king before the clock expires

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
alternatives, memoizing the position and quiet allowance. It checks both
examples without running any GPU code or reading five-piece results.

Download [Atlas 2](https://github.com/vdeturckheim/antichess-lab/releases/tag/atlas-v2)
into a clean repository root and run the following commands with Cargo,
a C++20 compiler and zstd. The last command also checks the separate
RQKvK witnesses from the [four-piece study](README.md).

```sh
gh release download atlas-v2 -R vdeturckheim/antichess-lab -p pawnless-4.tar.zst
shasum -a 256 -c data/pawnless-4.sha256
zstd -dc pawnless-4.tar.zst | tar xf -
cargo build --release --locked
target/release/atlas unpack compact build/puzzle-tables BKKvK NBKvK NKKvK RQKvK
bash bench/endgame-study/check-puzzles.sh build/puzzle-tables
```

In `puzzle.csv` the final column counts plies starting just before the
last move in that row. Positive means the player making that move wins.
Negative means that player loses. Zero is a draw. The first-move rows
use clock 96, except for the separate forced-capture example at clock 0.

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
```

The driver checkpoints each class. The optional slow independent
generation check takes the following form.

```sh
bash bench/five/build.sh five
build/five/five NBKKvK build/slow.i16
cmp build/slow.i16 build/clock-five/ranks/NBKKvK.i16
```
