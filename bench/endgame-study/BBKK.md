# The first sacrifice can take 96 plies

Start with **`7K/6K1/8/B7/8/8/8/k3B3 w - - 4 1`**. White has two bishops
and two non-royal kings. Black has a single king. All captures are forced
when available. The hundredth consecutive quiet ply draws, and a capture
resets the clock. There are no inherited repetition rights.

White can win with the clock at four. At five, Black can draw. White can
force the first capture within 96 plies, including the capture itself.
Against best resistance it is impossible to do so any sooner while keeping
a forced win. In the [illustrative line](results/bbkk-line.csv), White
starts e1g3 and eventually offers a king on c2. Black takes it with b1c2
at clock 99. White cannot win by taking Black's king.

## How rare is this?

Among 41,303,152 White-to-move wins in BBKKvK, exactly **1,892** need 95
quiet plies before the first capture. Every one has both bishops on the
same square color and Black's king on the edge. There are [237 diagrams
up to board symmetry](results/bbkk.csv). The example above is the only
one with four orientations. Each other diagram has eight. These are
counts of placements, with no filter for reachability from the opening.

| Side on move | White wins | Maximum quiet plies | Wins attaining it |
|---|---:|---:|---:|
| White | 41,303,152 | 95 | 1,892 |
| Black | 15,201,820 | 94 | 848 |

Here White minimizes the time to a first capture leaving a forced White
win. Black tries to avoid that outcome or delay it as long as possible.
All surviving four-piece wins after a capture finish within another 72
plies. Thus a clock reset suffices to guarantee the rest of the win. For
other materials a first capture can [conceal a draw](FIVE.md#a-first-capture-can-conceal-a-draw).

## Independent proof

[The CPU program](bbkk.cpp) reads just two Atlas 2 tables, BKKvK and BBKvK.
It indexes a pair of bishops, a pair of kings and the black king, keeping
every physical board orientation.

1. At a compulsory Black capture, any Black choice that avoids a White
   win suffices for Black. Seed distance zero if every choice leaves a
   winning four-piece position for White.
2. Traverse the levels in increasing distance. From a known Black-to-move
   position, reverse White's quiet moves, rejecting predecessors where
   White would be forced to take Black's last piece. The first winning
   continuation discovered gives White's shortest distance.
3. From a known White-to-move position, reverse Black's quiet king moves.
   Exclude predecessors with forced captures. Each remaining predecessor
   becomes winning for White when all Black replies have been covered.
   The last such reply determines the delay.

The queue empties after [96 levels](results/bbkk-levels.csv). Each marked
state has a finite decreasing strategy. The unmarked complement permits
Black to avoid a White win. A separate [forward checker](bbkk-verify.hpp)
replayed both turns at all 228,735,360 placements with the standard
antichess move generator, finding zero distance or outcome mismatches.
The cumulative counts also agree with the two independent turns in the
clock experiment at every starting clock.

## Reproduction

Download and unpack the [Atlas 2 archive](FIVE.md#verify-without-a-five-piece-table-or-gpu),
then run the following commands. The ordinary build needs a C++20 compiler
and roughly 1 GiB of available memory. The full audit also needs OpenMP.

```sh
target/release/atlas unpack compact build/bbkk-tables BKKvK BBKvK
bash bench/endgame-study/check-bbkk.sh build/bbkk-tables
OMP_NUM_THREADS=8 bash bench/endgame-study/check-bbkk.sh build/bbkk-tables --verify
```
