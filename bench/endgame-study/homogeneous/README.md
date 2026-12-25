# A 120-ply king endgame that fits a 100-ply clock

Take n identical White men against one Black man, with no pawns. Kings
are ordinary pieces. From a fresh clock, **every unclocked win remains
a win in the same optimal number of plies** in the published
[two- to seven-piece](../../seven/README.md) and
[eight-piece](../../seven/EIGHT.md) tables checked here. Even arbitrary
choices among the winner's tied fastest moves work.

The longest unclocked win for seven kings against one takes 120 plies,
yet their latest first capture under locally fastest play is on ply 88.
Five kings can take longer to reach a capture than seven.

| White vs one Black king | Max White-win DTM | Latest first capture with arbitrary fastest ties | Best tie-breaking, worst root |
|---|---:|---:|---:|
| Five kings | 104 | 96 | 88 |
| Six kings | 118 | 94 | ≤87 |
| Seven kings | 120 | 88 | ≤87 |

We checked 173 material orientations at publication, including 23 of
the 25 eight-piece orientations. The total was 1,870,786,487,424
placements and turns, counting colors as listed, including unreachable
positions. The [audit](audit.rs) prints current coverage and rejects any
additional class requiring a dedicated clock search. This study is
limited to the stated material families. Compare the quite different
[unrestricted five-piece results](../THRESHOLDS.md).

## Three sharp limits for using a distance table

Let L consecutive quiet plies cause a draw. A capture **on** ply L
is in time and restarts the count. We assume a fresh game history.
DTM means the optimal distance to termination, with the winner
minimizing and the defender maximizing. A locally fastest policy must
choose a move minimizing unclocked DTM at *every* winning turn.

* At **L = 96** every such policy wins against every defense. With 95
  plies, 64 positions have both successful and unsuccessful ways to
  break ties.
* At **L = 88** at least one such policy wins against every defense
  from each unclocked win. With 87 plies, 64 positions have none.
* At **L = 76** all unclocked outcomes and distances still hold with
  unrestricted play. With 75 plies, 56 wins in three kings against one
  become draws. [The separate sharp-limit study](SHARP.md) covers the
  extra deadlines. A winner can spend time gained on faster defensive
  replies to play a slower but clock-safe continuation.

The [summary](summary.csv) and [per-class rows](policies.csv) vary
only the deadline to the *first* capture. They apply directly to
ordinary L = 100 play with an initial halfmove clock from 0 through
13. For a globally changed rule at every reset, the upper guarantees
follow by induction over piece count. The 64 lower-bound examples
are in KKKKKvK where shorter tables are safe from 87 onward.

### A tie that costs six plies

Start with five White kings in
`8/1K6/K7/8/8/K7/7K/1k5K w - - 5 1`.
White can win in 104 plies. Follow the first 56 moves of the
[adverse tie line](lines.csv), the KKKKKvK group marked `all`.
The resulting position has clock 61 and White to move.

```text
2K1K3/5K2/8/8/1k4K1/8/5K2/8 w - - 61 29
```

| White move | Unclocked DTM via move | DTM with 39 plies to first capture |
|---|---:|---:|
| c8b7, c8c7 | 48 | 48 |
| f2g3, f2f3, f2e3 | 48 | 54 |

The latter three moves still win if White later departs from local
DTM play. [The calculation](example.cpp) checks both deadlines
against every defense and [lists all five tied choices](fork.csv).
For this puzzle, later clocks start at zero under the ordinary
100-ply rule. Each continuation has at most four White kings after
the first capture.

## Proof and checks

By compulsory capture and the single Black man, a White win must
start the capture sequence with Black taking a White piece. After
this first capture at least **2(n − 1)** more plies are required.
White must lose every remaining man, Black can take at most one per
turn, and White moves next. A nonempty homogeneous side cannot be
stalemated. Immobilization would require the set of friendly squares
to contain all neighbors of each friendly piece. Even the smallest
connected movement component, a bishop's color, has 32 squares.
An enemy on a target supplies a capture. For sliders one-step moves
suffice for this argument.

Thus, for unclocked distance d, even adverse tie choices reach the
first capture by d − 2(n − 1) on White wins and by d on Black wins.
The [7NvK scan](knights.csv) finds Black wins only up to 52 plies.
White wins there take at most 90, with the first capture by 78.
Outside that class and kings against a king, the published unclocked
maxima were at most 86.

[The CPU solver](kings.cpp) reads each signed K-versus-K rank once
in the initial scan. [Counting by turn and winner](kings.csv)
leaves 2,304,932 oriented candidates above the analytic cutoff of 87.
For those roots the solver recursively checks first-capture budgets.
After a quiet ply it decrements the budget. The defender can choose
any legal move. At a winner's turn choose either one or all locally
fastest moves according to the policy being tested. Every searched
edge strictly decreases unclocked rank. The finite first-capture
deadline also prevents circular proofs.

The solver records an interval at each searched index between the
greatest failed budget and least successful budget. A separate bitboard
pass checks each interval from its children, using independent moves
and indexing. Missing bounds use the analytic estimate above or the
trivial minimum of one. Intervals for the unrestricted DTM test also
carry remaining time relative to unclocked distance. There the total
deadline strictly decreases even when a slower move raises local DTM.
The bitboard pass checked 3,004,612 of these intervals for the L = 87
exceptions and the puzzle combined.

[The four example lines](lines.csv) show one worst defense to the
first capture for each maximum above 87. `some` uses favorable ties,
`all` adverse ones. Clock fields are zero throughout to show the
unclocked boards. [Separate Rust replay](replay.rs) checks legal
transitions, mandatory captures, repetition and line lengths. The
lines illustrate the exhaustive calculation. The original unclocked
Bellman checks remain a prerequisite.

## Reproduce

For an offline accounting check and independent replay from the
published data, run from the repository root.

```sh
src=bench/endgame-study/homogeneous
mkdir -p build/clock-kings
rustc --edition=2021 -O "$src/audit.rs" -o build/clock-kings/audit
build/clock-kings/audit "$src" | diff - "$src/summary.csv"
```

For a rerun of the 87–100 policy study, generate KK and NK with
[the seven-piece driver](../../seven/run.sh) and
[the eight-piece driver](../../seven/large.sh) first.
Use C++20 on a 64-bit little-endian host, zstd, SHA-256 utilities and
Rust. Reserve 50 GB of temporary disk and preferably 64 GiB of RAM.
The script streams 7NvK and memory maps the king files. It checks
the signed rank hashes against both published manifests.

```sh
bash bench/endgame-study/homogeneous/check.sh build/seven
```
