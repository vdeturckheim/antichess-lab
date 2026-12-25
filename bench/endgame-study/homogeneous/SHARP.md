# Why the global clock threshold is 76 plies

For the [covered homogeneous pawnless classes](README.md), 76 quiet plies
is the shortest fresh-clock limit that preserves every unclocked result.
It also preserves every optimal distance to termination (DTM). Capturing
on ply 76 is in time. We assume no prior history, and the clock resets
after every capture. This is a computational result conditional on the
[verified unclocked ranks](../../seven/README.md). It does not extend to
mixed material, pawns or games that start near a repetition.

## A lower bound from just four men

```text
8/8/7K/8/7K/K7/8/k7 w - - 0 1
```

In three kings against one, **56** White-to-move wins, including this
one, become draws at 75. Even if later clocks are unrestricted, White
cannot force a favorable capture by then. At 76 every win survives.
Counts include both board reflections independently.

The [lower-bound program](lower.cpp) constructs all legal successors
twice, by square array and bitboard. It compares the complete lists of
quiet successor IDs and the child table indices for Black captures.
White taking the last Black man always loses. Starting from no wins
with zero time, each additional ply permits any successful White move
or requires all Black replies to succeed. Only White wins in **two**
kings against one serve as favorable conversion outcomes. No
three-king ranks restrict move selection. An independent retrograde
solver uses the bitboard predecessors and a queue. It assigns a White
turn as soon as one successor wins, and a Black turn only when all
successors win. [Every layer](lower.csv) is checked cell by cell against
these distances and compared to the unclocked three-king win set.
With this rule a clock
can turn a decisive result into a draw but cannot reverse the winner.

## Upper bound by induction

After the first capture the table has fewer White pieces or is terminal.
Assume the smaller classes preserve their results and DTM with a fresh
76-ply clock. It suffices to prove the same for the first capture,
using unclocked ranks at conversion. The base case ends with one capture.
Draws persist because adding a draw boundary cannot create a win.

* In every class with maximum unclocked DTM at most 76 the claim is
  immediate. No stalemates with men on both sides occur in these
  families. A winning line always ends with a capture.
* For the remaining classes except five kings against one, [a full
  scan](sharp.cpp) applies the first-capture bound from [the policy
  study](README.md). For White wins subtract twice the number of White
  men remaining after the first Black capture from DTM. For Black wins
  use DTM directly. [The residual searches](sharp.csv) check that some
  locally fastest policy reaches a capture in time against every
  defense. All 10,929,768 critical indices passed. Each index represents
  four reflected boards. An independent bitboard pass validated
  30,794,515 cached intervals against child intervals.
* In five kings against one, Black wins take at most 12 plies. White
  needs a more flexible policy than always playing a locally fastest
  move. Here we compute the unrestricted optimum exactly.

## When a locally slower move helps

For five White kings against one Black king, vary only the deadline
until the **first** capture. Black must be the first capturer in a White
win. Thus the meaningful deadlines are odd with Black to play, even
with White to play. Entries for the other parity persist one more ply.

| First deadline | White-to-move wins lost | Survive but slower | Maximum extra plies among survivors |
|---:|---:|---:|---:|
| 58 | 64 | 1,696 | 8 |
| 60 | 0 | 968 | 8 |
| 64 | 0 | 64 | 4 |
| 66 | 0 | 0 | 0 |

Across both turns, every White win survives by 60, and optimal DTM
returns by 66. These limits concern the first capture only. Under the
globally changed rule the smaller tables require 76. For a standard
100-ply clock with no repetition history the 60 and 66 deadlines
correspond to initial halfmove counts of 40 and 34.

The [CUDA kernel](layers.cu) maintains one byte per table index.
Zero denotes no White win. Otherwise the value is the shortest forced
win under this deadline. A forced Black capture uses its original DTM.
Quiet White moves minimize over winning continuations, and Black
maximizes over all moves or escapes if any reply avoids the win.
The kernel shortcuts positions whose analytic bound fits the budget.
Each update reads the opposite turn only. A separate OpenMP program
inside the same executable generates 616,738,282 quiet edges by
square arrays, applies the recurrence without the shortcut in its
own buffer and compares **every** updated cell over [96 deadline
layers](layers.csv). Nonwinning White choices can be excluded because
they cannot become wins. The resulting proof is finite even where
a move increases unclocked DTM. In optimal clock-aware play a repeated
position before a capture would have to be winnable faster with less
time left, contradicting monotonicity. Captures reduce the piece count.

[One GB10 run](timing.csv) took 2.16 seconds for kernels and result
readback, 4.59 seconds for CPU graph construction and 15.09 seconds for
four-thread verification. The measured total of 22.14 seconds excludes
rank generation, decompression and file input. This compares different
algorithms and workloads on shared hardware. It cannot establish a GPU
speedup for proof search.

## Reproduce

From the repository root, after generating the KK and NK archives as
in [the policy study](README.md), use C++20, CUDA, OpenMP, Rust, zstd
and sha256sum. Allow 40 GB temporary disk plus overhead and preferably
64 GiB RAM. The script defaults to SM 121 on ARM. It checks SHA-256
before using each input, decompresses the large tables one at a time
and compares the deterministic outputs. The published runs split
the CPU and GPU tasks across hosts.

```sh
src=bench/endgame-study/homogeneous
bash "$src/sharp.sh" build/seven
```

For accounting checks with only the checked-in data, first run the
[base audit](README.md), then run the following.

```sh
mkdir -p build/clock-sharp
rustc -O --edition=2021 "$src/sharp.rs" -o build/clock-sharp/audit
build/clock-sharp/audit "$src"
```
