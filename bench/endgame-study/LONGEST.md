# A 144-ply clocked win

In **`N5K1/8/8/B7/8/8/8/k6B w - - 0 1`**, White can force victory in
144 plies. Black can prevent a faster win. Both sides have ordinary
non-royal kings and captures are compulsory. The clock starts at zero
with no inherited repetition history. A capture resets the clock and
the hundredth consecutive quiet ply would draw.

This is the longest win in NBBKvK with that starting clock. There are
**200** positions attaining it, [25 after board symmetry](results/longest-positions.csv).
All have White to move. The corresponding maximum for White wins with
Black to move is 143 plies, attained in 168 positions.

| Ply in the [first line](results/longest-line.csv) | Black's capture | Clock before capture | Further plies |
|---:|---|---:|---:|
| 40 | c3b3 | 39 | 104 |
| 140 | g8f8 | 99 | 4 |
| 142 | f8e7 | 1 | 2 |
| 144 | e7f6 | 1 | 0 |

White starts a5c7, one of three equally fast wins. The first sacrifice
leaves a knight, bishop and king facing a king. The second capture
occurs on the **last available ply**. White eventually runs out of pieces.

A different starting position, **`4B3/8/6K1/8/8/4B3/8/1k5N w - - 0 1`**,
requires 110 plies without a clock. From a fresh clock it takes 140,
an extra 30 plies. Only e3b6 meets this new deadline. The [second
line](results/delay-line.csv) again depends on a second capture right at
clock 99. Both files include the full legal move count and the number
of distance-optimal choices at every step.

## Independent reconstruction

[The standalone CPU program](longest.cpp) uses three published four-piece
tables. It has no five-piece input. The two-ply recurrence is similar to
the [NRQKvK solver](RACE.md#a-two-ply-update), with one important
difference. A forced capture into NBKvK could leave a win that no longer
survives the clock. So the program solves **NBKvK with a clock first**.

White can never take Black's lone king and keep winning. For a White win
the next capture must belong to Black. Compute one layer for each
possible number of Black turns before a first capture is required.
Starting with clock h, that number is the integer part of (100 − h) / 2
with White to move and (101 − h) / 2 with Black to move.

* At a Black capture in NBKvK the remaining material has at most three
  pieces. No decisive continuation there needs more than 47 plies.
* At a Black capture in NBBKvK use the just-computed fresh NBKvK result,
  or unclocked BBKvK or NBBvK ranks. The latter two have maximum
  distances of 72 and 78 respectively.
* With no capture available to Black, every possible reply must leave
  a White win in the previous layer. Take the longest continuation.
  On White's turn take the shortest available winning move.

[Layer totals](results/longest-summary.csv) agree with the main five-piece
GPU calculation on White-winning counts and maximum distances for each
turn at all 100 starting clocks. The program reconstructs the lines with
the project's separate square-array generator, examining every legal
alternative at each node and checking that the distance decreases by
one each ply. A line illustrates one defense. The table recurrence is
what establishes the guarantee against every defense.

The 110-ply comparison uses an additional 52 rounds with unclocked
four-piece cutoffs. A first capture by Black leaves three White pieces
to be taken, requiring at least another six plies. Any strategy winning
within 110 must therefore reach the first capture within 104 plies. A
52-round search covers every such strategy and finds one taking 110.

## Reproduction

Use the [Atlas 2 download and extraction commands](FIVE.md#verify-without-a-five-piece-table-or-gpu).
The reconstruction needs C++20, OpenMP and about 5 GiB free memory.
The retained layers enable complete line reconstruction.

```sh
target/release/atlas unpack compact build/longest-tables NBKvK BBKvK NBBvK
OMP_NUM_THREADS=8 bash bench/endgame-study/check-longest.sh build/longest-tables
```
