# Two fastest moves, only one of them still wins

Black to move in **`3N3N/8/8/8/2n1k3/8/8/7N b - - 94 48`**.
There are five safe quiet plies left. The black knight is on c4.
Without the clock exactly two moves win in ten plies.

| Move | Unclocked result | Clocked result |
|---|---:|---:|
| c4e5 | Black wins in 10 | Black wins in 10 |
| c4b6 | Black wins in 10 | Draw |

The [complete list](results/ties-choice.csv) shows why a tie-break
matters. The first move lets Black force the first capture after at
most three quiet plies on a fastest line. The second can require
seven. Even if Black subsequently abandons fastest play, a search
through the first capture or clock expiry confirms the draw after c4b6.
Other moves still win more slowly.

## The trap can begin at clock zero

Start at **`8/8/8/5N2/4N3/8/1n6/1k4N1 b - - 0 1`**. Black can force
a win in 104 plies. The [recorded defense](results/ties-line.csv)
reaches the diagram above after 94 quiet plies. Black always picks a
move optimal for the unclocked distance. White exploits the tie on
move 48 and the line reaches a draw at 100 consecutive quiet plies.

All first-capture children in this material have unclocked distance
at most 49. Future resets cannot explain a failure when starting with
a fresh clock. The unclocked and clocked winners agree throughout
NNNvNK at clock zero. Every forced win keeps its original distance.
Even so, in [208 starting positions](results/ties.csv), the winner can
draw through careless tie-breaking.

| Turn | Black wins | Fresh-clock positions sensitive to ties |
|---|---:|---:|
| White | 61,022,292 | 184 |
| Black | 116,037,100 | 24 |

## Reproduction and interpretation

[The independent CPU reconstruction](ties.cpp) uses all physical
orientations. It indexes three interchangeable White knights and two
distinct Black men. The calculation starts at forced captures and
reads their continuation from Atlas 2. A queue ordered by termination
distance traverses quiet moves backward. A Black win is proved on the
first winning reply. A White loss requires every legal move to have
been covered.

For each Black win, restrict Black to moves minimizing unclocked
distance. Over all policies satisfying that restriction compute the
smallest and largest numbers of quiet plies White can force before
the first capture. White maximizes both quantities over *all* replies.
Black takes the minimum for the first and maximum for the second over
all its tied fastest moves. Captures give zero quiet plies.

At starting clock zero a tie-sensitive position has a lower bound
below 100 and an upper bound of at least 100. In the illustrated root
the two numbers are 89 and 101. A second pass checks the distances
and both policy bounds with forward legal move generation over all
304,980,480 positions and turns. At the final choice the program
also solves the clocked game by exhaustive search to the next reset
or draw with no five-piece lookup. In the choice file zero marks a draw.

Use the [Atlas 2 download and extraction commands](FIVE.md#verify-without-a-five-piece-table-or-gpu),
then run with C++20, OpenMP and about 3 GiB free memory.

```sh
target/release/atlas unpack compact build/tie-tables NNNvN NNNvK NNvNK
OMP_NUM_THREADS=8 bash bench/endgame-study/check-ties.sh build/tie-tables
```
