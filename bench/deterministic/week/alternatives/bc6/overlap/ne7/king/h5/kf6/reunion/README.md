# A White win after 28...Kf6 in the 2.b4 line

**29.Ne2 wins against all eight replies.** This finishes one of the
six open cases in the [28.Rxh3 study](../../README.md). Together those
certificates now cover **five of the ten replies to 28.Rxh3**. The
remaining defenses there are 28...Kf8, ...Kg6, ...Kg7, ...Kg8 and ...g4.
The opening and the earlier 20.Kc4 position remain unresolved.

The two [complete histories](sign.tsv) reach the same position. The
first goes through 8...b5 9.cxb5 Ba6 10.bxa6 c5 11.Kc3, the second
through 8...c5 9.Kc3 b5 10.cxb5 Ba6 11.bxa6. Both continue through
11...e5 and 23.Nc2 Bb4. White eventually plays 25.axb8=K h5 26.g4
hxg4 27.h3 gxh3 28.Rxh3, then Black chooses 28...Kf6.

```
1K6/8/5k2/4p1p1/1N6/4P2R/8/6N1 w - - 1 29
```

Both independent replayers check the complete move stream under each
history. The results agree on 12,059,308 distinct states, 7,476,752
White choices, 173,228,970,587,839,307,695,388 visits if unfolded
and a maximum depth of 206 plies. The two histories share one decision
stream. Count this as **one position**, checked under two prefixes.

## Why the two rook moves matter

After 29.Ne2, the three difficult replies are ...Kf7, ...Kg6 and ...Kg7.
White plays 30.Nd4, inducing the forced 30...exd4, then 31.exd4. There
are 26 legal reply histories from there. The [first new parent](../hold/)
handled ...Kf7. The two most stubborn replies to the knight trade were
31...g4 with the black king on g6 and on g7.

| Black king | White move | Continuation |
|---|---|---|
| g6 | 32.Rh8 | Meet ...g3 with 33.Nd5, avoiding the immediate d-pawn race. |
| g7 | 32.Rh5 | Meet ...g3 with 33.Nd5 again. After ...Kg6, 33.Rh8 brings us to the first line with two extra plies on the clock. |

This allowed a previous strategy to supply decisions in an interrupted
branch. One earlier proposal had already failed a draw-clock check.
Reusing the same board therefore still required checking the new
history, including the two extra plies. See [how the search and repairs
worked](method.md), [the raw measurements](search.tsv) and the
[guide prefix data](retained.tsv).

## Replay

Use Linux, Bash, C++23 and zstd with the standard week executables.
The WHITE_DAG_BIN environment variable may point at the existing
directory containing verify and verifybits. Otherwise the script uses
the week directory or builds the pair. No tablebases or GPU are needed.

```bash
d=bench/deterministic/week/alternatives/bc6/overlap/ne7/king/h5/kf6/reunion
t=$(mktemp -d)
bash "$d/replay.sh" "$WEEK_BIN" "$t/check"
```

The script derives both prefixes, compares the resulting FENs,
decodes the [rank stream](choices.zst) and checks it from scratch
using both full histories. The rank encoding stores only White move
choices. Black's legal replies are regenerated in each implementation.

The archive is 4,006,296 bytes. Decoding reproduced the original stream
byte for byte. Individual replay timings on the shared GB10 host were
15.12 and 92.49 seconds with the 8...b5 history, then 13.29 and 93.80
seconds with the 8...c5 history. The two histories were tested
concurrently. Peak resident memory per process was below 3.2 GiB.
These measurements cover verification of a completed strategy.
They exclude the time taken to discover it.
