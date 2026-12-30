# Replaying a strategy once per board

After [30.Rh1 Rh4 31.Rxh4 Ng5](../../calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/) the two paths below reach the same board with different quiet clocks. **Black wins on both.** The second order covers another White choice after 32.Rh3 Nxh3, bringing that branch from one to two of nine. [Seven are still open](remaining) in this package.

| Route | Quiet plies at entry |
|---|---:|
| 32.Kd3 Kd7 33.Rh3 Nxh3 | 0 |
| 32.Rh3 Nxh3 33.Kd3 Kd7 | 2 |

```text
After 33...Nxh3 or 33...Kd7
8 . . . . . . . .
7 . . . k p p . .
6 . . . . . . . .
5 . . . . . . . P
4 . . . . . . . .
3 . . . K . . p n
2 . . . . . . . .
1 . . . . . . . .
  a b c d e f g h
White to move
```

[Both replays](verified) of the [original proof](../../calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1b/) cover 3,184,982 states and 209 plies. We appended the choice of ...Kd7 to the history ending in 33.Kd3 by prepending that move to the strategy. [Both standalone checkers](verify-dag) independently accepted this parent, including the extra state. The [transfer script](rook.sh) also checks legality and compares the sibling list. [Elapsed time](transfer.time) includes all checks and the comparison.

## Safety argument

The input is a file of moves in the existing depth-first format and one opening history per line. Both rules implementations independently replay the entire list. They require matching placement, player to move and en passant marker before sharing work. No position hashes or values are supplied by the searcher.

* Reject a graph that intersects **any** earlier placement and turn on **any** input history. Ignore en passant for this conservative repetition check. The independent graph traversals also reject active cycles and a return after the en passant right expires.
* The largest initial quiet clock gives the worst reachable clock on every fixed path. A capture or pawn move resets every incoming value to zero. A quiet move adds one to each. These operations preserve order. The maximum prefix length and longest suffix give a separate upper bound on total length. No single history needs to attain both maxima. Each test has to hold for every path.
* The [array checker](array.cpp) computes quiet suffixes while returning from recursion. The [bitboard checker](bits.cpp) propagates clocks in [topological order](../forward/). Each checks every opponent move, requires legal winning decisions, rejects trailing moves and enforces the existing 512-ply and conservative quiet-clock bounds. The [wrapper](check.sh) emits results only on agreement. Failure leaves the claim unresolved.

## Matched comparison

One Linux GB10 ran both rule engines sequentially for every trial, in separate, shared, shared, separate order. Each timed interval includes process startup, reading a decoded stream, both checks and output comparisons. It excludes compilation, decompression and search. Both modes use the same binaries. Separate mode calls each checker on each history. Shared mode supplies all the histories in one call to each checker.

| Fixture | Histories | Mean separate | Mean shared | Ratio | Maximum RSS in either mode |
|---|---:|---:|---:|---:|---:|
| [Black after 17.Kc2](../../b6/reorder/kc2/) | 6 | 19.650 s | 3.050 s | 6.44× | 477,376 KiB |
| [White after 11.Rxg6](../../bishop/lab/nh6/rg1/) | 2 | 1.770 s | 0.865 s | 2.05× | 120,320 KiB |

[Raw measurements](times.tsv) have only two observations per mode under concurrent load. These ratios concern repeated verification only. They cannot establish how much faster the search solves an opening. [All four workers](cluster.tsv) also ran the fixture tests, rejection tests and integrated Kc2 replay. These timings include building the route and decoding helpers, with the checkers prebuilt. Worker 3 initially lacked ranks.cpp in its test checkout. The recorded run followed source synchronization.

## Reproduction

```bash
w=bench/deterministic/week
d=$w/bridge/transpositions
t=$(mktemp -d)
bash "$d/build.sh" "$t/multi"
bash "$d/test.sh" "$t/multi" "$t/fixture"
bash "$d/compare.sh" "$t/multi" "$t/fixture" "$t/abba"
bash "$w/build.sh" "$t/week"
SHARED_VERIFY="$t/multi" bash "$w/b6/reorder/kc2/replay.sh" "$t/week" "$t/replay"
bash "$d/rook.sh" "$t/multi" "$t/week" "$t/transfer"
cmp "$t/transfer/verified" "$d/verified"
cmp "$t/transfer/verify-dag" "$d/verify-dag"
cmp "$t/transfer/remaining" "$d/remaining"
```

To check a different shared strategy run `bash "$d/check.sh" "$t/multi" black moves.dag <keys`. Use `white` for a White strategy. The two fixtures require 16 rejections across both engines, covering duplicate or mismatched roots, prefix repetition, skipped capture, empty input, truncation, extra moves and the wrong side.
