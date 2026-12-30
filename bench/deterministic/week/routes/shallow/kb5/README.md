# Black answers 13 of 16 moves after 13...Kb5

This is a partial Black strategy in antichess. It starts from either history below. The first moves differ in which Black minor piece takes White's queen.

```text
1.c4 b5 2.cxb5 d6 3.Qa4 Na6 4.Qxa6 Bxa6 5.bxa6
1.c4 b5 2.cxb5 d6 3.Qa4 Ba6 4.Qxa6 Nxa6 5.bxa6

5...Qb8 6.b3 Qxb3 7.axb3 Kd7 8.Na3 Kc6 9.Nb5 Kxb5
10.Rb1 Kxa6 11.Ba3 Ka5 12.Bxd6 exd6 13.Rd1 Kb5

8  r . . . . b n r
7  p . p . . p p p
6  . . . p . . . .
5  . k . . . . . .
4  . . . . . . . .
3  . P . . . . . .
2  . . . P P P P P
1  . . . R K B N R
   a b c d e f g h
White to move
```

White can still try **14.d3, 14.f3 and 14.g3**. The [archive](codec/) covers 14.Ra1, Rb1, Rc1, b4, d4, e3, e4, f4, Nf3, Nh3, g4, h3 and h4. Even closing the three gaps would settle only this position. Solving 7...Kd7 also requires a strategy against every other White choice earlier in the line. The opening count remains unchanged.

## Why 14.g4 took a separate search

Black wins with **14...Ne7**. The [initial split](initial.tsv) covered 15 of 17 replies. White's 15.f3 and 15.d4 both require further search in this experiment. Black can play 15...Rc8 in either case. After 15.f3 Rc8 16.Kf2, a [direct search](direct.tsv) exhausted 125 million slots. Separating Black's legal choices found 16...Nc6. The [entire 15.f3 proof](f3.tsv) uses 33,038 distinct states.

The harder line in the [input manifest](manifest) continues

```text
15.d4 Rc8 16.Kd2 c5 17.dxc5 dxc5 18.g5 g6 19.b4 cxb4
20.Kc2 Rxc2 21.Rd7 Rxe2 22.Rxe7 Rxe7 23.Bxb5 a6
```

The [133 inputs](inputs) include a 3,199,419-state strategy after 23...a6. Black can lose its king and continue playing. The rules require captures and make stalemate a win for the player without a move.

The [merged proof](log) for 14.g4 has 4,384,147 distinct states, 2,737,125 Black decisions and a maximum continuation of 194 plies. [Assembly](join.time) took 4.51 seconds. Independent [array](array.time) and [bitboard](bits.time) checks of that strategy on both histories took 10.24 and 27.40 seconds on a shared GB10. These exclude search. Timing columns are elapsed seconds, user CPU seconds, peak RSS in KiB and exit status.

## Reproduce offline

On Linux with C++23, Bash, GNU tools, SQLite and zstd headers and the zstd CLI, run from the repository root

```bash
w=bench/deterministic/week
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/routes/shallow/kb5/replay.sh" "$t/week" "$t/check"
```

The script regenerates the legal moves under both histories, checks the three omissions, decompresses the strategies, checks digests and compares both independent replays with the [26 signed results](verify). No tablebases are needed. Columns are the full history, sign relative to the side to move, expanded node count, distinct states, Black decisions and longest continuation in plies.
