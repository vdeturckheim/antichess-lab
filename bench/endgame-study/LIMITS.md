# Five-piece antichess under a 100-ply draw clock

A fresh clock converts **56,285,028** decisive positions to draws.
The largest fresh-clock delay among wins that survive is **32 plies**.
Across every initial clock from 0 through 99, the largest delay is
**100 plies**. These figures cover 714,798,000,000 positions and turns
in all 875 pawnless five-piece classes.

| Side to move | Win | Draw | Loss |
|---|---:|---:|---:|
| No clock | 405,410,416,180 | 35,949,158,112 | 273,438,425,708 |
| Fresh clock | 405,371,718,072 | 36,005,443,140 | 273,420,838,788 |

Of the new draws, 38,698,108 start as wins and 17,586,920 as losses.
Only **48,024** fail at the first capture deadline. Another
**56,237,004** admit a strategy for reaching a favorable capture in
time, then fail when the defender can force a draw under a later clock.
Treating the first reset as a successful conversion misses more than
99.9% of the changes.

The first-deadline failures occupy only four classes. The last column
counts positions reaching each maximum. The first capture itself is
included in the deadline.

| Material | First deadline failures | Latest required capture | Positions at that deadline |
|---|---:|---:|---:|
| NKKvRK | 12,088 | 112 | 24 |
| NRKvNK | 8,664 | 112 | 48 |
| RKKvNK | 22,920 | 110 | 8 |
| NNKvNK | 4,352 | 109 | 8 |

At a fresh clock 848,756 positions take longer to win. In 3,091,496
positions the winner must sometimes depart from locally fastest play
to preserve the win. Those include every slower win. Another 4,799,264
allow some locally fastest winning strategy but a poor tie-break can
lose the win. The [176-ply example](ROOK.md) illustrates the longest
clocked win. The [analysis of longer draw rules](THRESHOLDS.md) finds
the shortest deadline preserving each property.

The 100-ply delay occurs only in NRQKvK. [Seven diagrams](FIVE.md#all-seven-diagrams-for-this-material)
up to board symmetry give 112 oriented position-clock pairs. The result
for a fresh clock and this worst case over arbitrary clocks require
different coverage arguments.

We count all non-overlapping pawnless placements in one color orientation,
both turns and all board orientations. A capture is compulsory when
available and resets the clock. The hundredth consecutive quiet ply draws.
A player without pieces or legal moves wins. No check or castling rules
apply. There is no earlier repetition history. See the [full model](README.md#model).

## Fresh clock

A decisive position with unclocked distance below 100 cannot be affected.
Under locally shortest play by the winner, the remaining distance falls
at every move, including every reply by the defender. Every such strategy
wins before the limit. If neither side has a finite winning strategy,
introducing a draw boundary cannot create one. Thus a class with both
unclocked maxima below 100 needs no additional search.

[The fresh-clock calculation](fresh.rs) matches each searched table by
SHA-256 and both unclocked summary rows against the five-piece census.
It merges four statistics per material and clock, split by turn and
original result. The new WDL counts move the newly drawn wins and losses
into the draw column. Any draw missed by turning off the clock at the
first capture must have a route to NBKvK or NKKvK. Only those four-piece
materials suffer fresh-clock draws.

## Arbitrary starting clock

For an originally decisive position that remains decisive, define the
delay as the increase in plies to termination with optimal play. The
winner minimizes duration and the defender maximizes it. A clock cannot
make the opposite player win. It also cannot give the original winner
a faster strategy, as the same strategy would work without a clock.

The following observation bounds the possible delay using **only the
four-piece children**. It permits an exhaustive test for a delay of 100
plies without running 100 layers for every five-piece table.

### No pawnless stalemate with one to four pieces

An interior man has at least four one-step targets or knight jumps, so
three friendly blockers cannot immobilize it. An enemy target enables
a capture. If all men are on the rim, any man except a corner rook has
a move to the interior. Blocking a corner rook requires adjacent friendly
men, which have a move to the interior themselves.

[The checker](ceiling.rs) also enumerates all 679,120 nonempty occupancies
of up to four friendly pieces. For each occupancy it finds a friendly
square with an available step or jump for *every* piece type. Consequently
any finite win must end on a capture and the player on move then wins.
Two wins for the same player from the same turn have the same parity.

### Bound after a capture

Let `t = 99 − h` for initial clock h. There are t safe quiet plies left,
then a capture must occur on or before ply t + 1 for a win to remain
possible. Suppose every four-piece child has unchanged fresh-clock
outcome and distance. Let M be the largest unclocked distance in those
child materials, counting a terminal capture as zero remaining plies.

* A clocked win takes at most t + 1 + M plies.
* An unclocked win in at most t + 1 plies survives without delay. Its
  first capture must occur by that deadline. Thereafter the winner can
  use the optimal fresh-clock policy in the child, preserving the deadline.
* Hence a delayed win originally required at least t + 2 plies. Its
  delay is at most M − 1, rounded down to an even number by parity.

The [Atlas 2 maxima](../../data/pawnless-4.csv) exceed 100 only in NBKvK,
RQKvK, NKKvK and NBQvK. All other four-piece materials have unchanged
fresh-clock outcomes and distances, as checked in the [four-piece
study](README.md#four-piece-results-from-a-fresh-clock). No parent
avoiding these four materials can have a delay above **98**.

Across 875 color-normalized classes, only **38** can reduce to any
of those four materials. Each has ten one-piece extensions, with NBKKvK
and NBQKvK each counted twice. The checker independently generates the
four- and five-piece multisets, tests every possible removal and handles
color exchange for balanced children. A material-based upper bound
applies even if some reductions are never reachable as legal captures.
The [seven 100-ply examples](FIVE.md#all-seven-diagrams-for-this-material)
already supply a matching lower target for the search of the 38 classes.

## The first capture

For each unclocked winner ask for the fewest quiet plies before it can
force a favorable first capture. After that capture ignore the clock.
A win in d plies needs at most d − 1 quiet plies. Consequently every
class with maximum DTM below 96 falls short of the known [95 quiet
plies](BBKK.md) in BBKKvK. We computed all clock rows for every class
at or above that cutoff.

For clock h, subtract `hidden_after_reset` from `drawn`. The difference
counts wins needing at least 100 − h quiet plies before capture. If
the first positive value occurs at h greater than zero, the maximum
is exactly 100 − h and the value counts its occurrences.

For classes with failures at h = 0 we need longer deadlines.
The [forward CPU study](ROOK.md) handles NKKvRK and RKKvNK.
For [the other cases](results/horizon.csv) a [bounded search](horizon.cpp)
starts at 100. It drops roots already proved successful and increments
the deadline until no failures remain. On quiet moves the original winner
can choose any move preserving the unclocked win. The defender may choose
any legal reply. An unclocked DTM no greater than the remaining budget
certifies success. Cached successes transfer only to equal or larger
budgets and failures only to equal or smaller budgets. The quiet budget
strictly decreases along each searched path. Two searches use bitboards
and square arrays with separate index maps. Their failing index sets
must agree at every deadline. The first layer is independently checked
against the GPU count for each turn.

## Coverage and computation

The 875-class unclocked census has 76 classes reaching DTM 100.
We used [two-pass CUDA clock evaluation and CPU replay](FIVE.md#gpu-census-method)
for 89 classes, including all 76, all potential source materials
for the 100-ply delay and all candidates for the longest wait before
capture. In 22 classes the fresh-clock WDL changes, with 19
having failures hidden behind resets.

The [projection checker](subsets.cpp) rotates and color-normalizes
each four-man subset independently and compares its signed ranks to
Atlas 2 at every non-overlapping placement and turn. The
[334 projections](results/subsets.csv) yielded 7,652,468,544 comparisons
with no mismatches. Different parents can share the same child material.
[The independent public probe](results/syzygy.csv) covers 20,932
position visits plus 41,475 legal alternatives using Shakmaty and public
[Syzygy WDL tables](../cross-check/README.md). This checks outcome
signs on the examples and selected cursed wins and blessed losses.
Distances and altered draw deadlines depend on the explicit searches.

Summing the second-pass cumulative times across [GB10 runs](results/workers.csv)
gives 2,079.7 s, including 697.3 s of CUDA work and readback, and 950.1 s
of CPU comparison and reporting. These sums include both clock passes
and exclude unclocked rank generation. 1,049.9 s in the generation logs
covers reverse graph construction, solving and CPU verification.
Runs shared machines with other research and were interleaved through
a per-machine lock. The totals do not measure wall time for the entire
campaign. For matched processor comparisons see [the race](RACE.md).

## Reproduce

For a quick audit use the published counts and hashes with Rust, gzip,
awk and Bash. This verifies the accounting and coverage, with no table
download. The second command separately tests the public Syzygy outcomes
using the local cache from [the cross-check](../cross-check/README.md).

```sh
src=bench/endgame-study
bash "$src/audit.sh"
# Shakmaty replay of the 880 predecessors, both policy lines and 176-ply line
cargo test --locked --release --manifest-path bench/cross-check/Cargo.toml --bin check-clock
# Prepare the public cache once with bash bench/cross-check/fetch.sh
bash "$src/check-syzygy.sh"
```

The audit rebuilds [fresh-clock WDL](results/five-fresh.csv),
[delay bounds](results/five-delay.csv) and
[first-capture bounds](results/five-quiet.csv). An empty measured
column means only the stated upper bound applies to that class.
See [the policy study](THRESHOLDS.md) for independent reconstruction
of the first-capture and policy thresholds from four-piece data.

For the CUDA calculations use Linux, CUDA 13, C++20 with OpenMP,
Rust and about 110 GB free space, excluding the public Syzygy cache.
The defaults target GB10 and 20 CPU threads. Keep about 95 GiB of
unified memory available. Run from a clean build directory. These
commands assume the checked-in [five-piece census](../five/README.md).
For independent regeneration of its unclocked inputs follow its own
instructions first.

```sh
export LC_ALL=C
src=bench/endgame-study
out=build/rebuilt-clocks
mkdir -p "$out"
bash "$src/run.sh"
bash "$src/run-five.sh"
bash "$src/targets.sh" bench/five/results > build/clock-targets
bash "$src/run-extra.sh" build/clock-targets
bash "$src/run-subsets.sh" build/clock-five build/clock-extra
bash "$src/run-preserve.sh" build/clock-five build/clock-extra > "$out/preserve.csv"
bash "$src/run-horizon.sh" build/clock-five build/clock-extra > "$out/horizon.csv"
bash "$src/export.sh" four build/clock-study "$out"
bash "$src/export.sh" five build/clock-five "$out"
bash "$src/export.sh" extra build/clock-extra "$out"
diff "$out/preserve.csv" "$src/results/preserve.csv"
diff "$out/horizon.csv" "$src/results/horizon.csv"
diff build/clock-subsets/subsets.csv "$src/results/subsets.csv"
for group in four five extra; do
  diff "$out/$group-summary.csv" "$src/results/$group-summary.csv"
  cmp <(gzip -dc "$out/$group-clocks.csv.gz") <(gzip -dc "$src/results/$group-clocks.csv.gz")
done
```

The first twenty classes use [the original experiment](FIVE.md).
The remaining runs use the same code with `FIVE_MASK=1` to schedule
unclocked reverse search with bitmaps. [The supplemental summaries](results/extra-summary.csv),
[clock layers](results/extra-clocks.csv.gz),
[decision examples](results/extra-decisions.csv.gz),
[rank hashes](results/extra-raw.sha256),
[unclocked rows](results/extra-unclocked.csv),
[generation times](results/extra-generation.csv) and
[clock times](results/extra-runtime.csv) follow the original formats.
Timing fields vary on rerun.
