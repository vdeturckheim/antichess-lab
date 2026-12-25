# A 176-ply win and a 112-ply first capture

Both records here involve three White men and two Black men. The kings
can be taken like any other piece. The two questions require different
strategies.

## Finish the game as fast as possible

With the [fresh 100-ply clock](README.md#model), the following diagram
is a White win in 176 plies. The knight move d5e7 is the only one of
19 legal moves achieving that distance.

```text
8/6K1/8/3N4/r7/8/8/k6K w - - 0 1
```

In the [full optimal line](results/NKKvRK-line.csv), White's king takes
the rook on ply 91. This resets the clock, leaving 85 plies to the end.
Black's king takes the knight on ply 172 and both White kings on plies
174 and 176. The table below counts physical positions, including all
rotations and reflections, with the stated side to move and **White**
winning. A defender chooses the longest continuation.

| Material | Turn | White wins | Max DTM | Positions at max |
|---|---|---:|---:|---:|
| NKKvRK | White | 275,477,500 | 176 | 288 |
| NKKvRK | Black | 145,672,928 | 175 | 480 |
| RKKvNK | White | 221,217,252 | 144 | 10,856 |
| RKKvNK | Black | 94,494,012 | 143 | 5,996 |

Switching the rook and knight between players gives a second
[optimal line](results/RKKvNK-line.csv) with captures at 97, 140, 142
and 144. In both lines the last capture wins for the side that loses
its last man.

## Reach a favorable capture as fast as possible

Start without the clock. Among strategies preserving the win, minimize
the time to the first capture against a defender maximizing it. Even
the fastest such sacrifice can miss the 100-ply deadline.

| Material | Longest forced wait | Positions | Distinct up to symmetry | Fresh draws from first deadline | Additional fresh draws from later deadlines |
|---|---:|---:|---:|---:|---:|
| NKKvRK | 111 quiet + capture | 24 | 3 | 12,088 | 2,600 |
| RKKvNK | 109 quiet + capture | 8 | 1 | 22,920 | 0 |

The four representatives are White to move. The last column below gives
one fastest first move. The linked lines cover every representative.
Clock fields stay zero in these files because the model is unclocked.

| Material | Board | Move |
|---|---|---|
| [NKKvRK](results/NKKvRK-first.csv) | `7K/6K1/8/8/8/8/8/rk1N4` | d1f2 |
| NKKvRK | `7K/6K1/8/8/8/3N4/8/rk6` | d3f2 |
| NKKvRK | `6KK/8/8/8/8/8/8/rk4N1` | g8f7 |
| [RKKvNK](results/RKKvNK-first.csv) | `3R4/8/1K6/8/8/8/8/nk4K1` | b6c5 |

For the first diagram the win survives very different deadlines
depending on what White optimizes. See [the policy thresholds](THRESHOLDS.md).

## Verification without a five-piece input

[The CPU program](rook.cpp) reads only four-piece Atlas 2 ranks.
It enumerates unordered pairs of White kings, the two other piece
squares, and Black's king in a ten-square triangle. A diagonal anchor
gets weight four and every other anchor weight eight. For each quiet
allowance t it computes three outcomes for White.

* A capture reaching a White win in the child contributes its distance
  plus one. The algorithm recomputes the NKKvK reset from its own
  50 Black-turn layers, finding 40 White-turn and 64 Black-turn wins
  lost to the deadline. The other child materials are below the limit.
* A separate sentinel records a White win if later clocks are ignored.
  A larger sentinel or absence of winning children denotes no win even
  in that relaxation.
* With no capture available, t = 0 fails immediately. Otherwise White
  takes the best continuation from the previous layer. Black chooses
  the worst. A single Black reply escaping the win suffices to refute it.

The [NKKvRK](results/NKKvRK-summary.csv) and
[RKKvNK](results/RKKvNK-summary.csv) summaries include all t through
the first plateau after t = 99. The `direct` column counts White wins
with no later deadline. A first arrival at t proves a minimum first
capture deadline of t + 1. The `white_wins` and `dtm` columns retain
the ordinary 100-ply limit after every reset, even when t exceeds 99.
Those extended rows test a relaxed *first* deadline only. Their FENs
use zero when the allowance cannot be expressed as a legal halfmove
clock. The fresh clock is exactly t = 99.

[The audit](quiet.rs) compares direct counts, full wins and maximum
distances against the GPU experiment for both turns at all 100 ordinary
clocks in both materials. The CPU program replays the examples using
the square-array move generator. It checks all quiet alternatives in
the first-capture lines and all legal alternatives throughout the
clocked lines. [The Syzygy checks](syzygy.rs) independently test the
unclocked signs and legal transitions, including the final captures.
The files illustrate optimal play. The exhaustive calculations supply
the proof against other defenses.

Use the [Atlas 2 download instructions](FIVE.md#verify-without-a-five-piece-table-or-gpu),
C++20 with OpenMP, and about 6 GiB of memory.

```sh
target/release/atlas unpack compact build/rook-tables RKKvK RKKvN NKvKK NKvRK NKKvK NKKvR RKvKK
OMP_NUM_THREADS=8 bash bench/endgame-study/check-rook.sh build/rook-tables
```
