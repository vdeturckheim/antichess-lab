# White wins against 5...Qxa2

**Play 6.Rxa2.** The result is conditional on public giveaway table values. It covers one of four compulsory Black queen captures after 5.Qc2. The value of 1.c4 remains open in this project.

```text
1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxa2
6.Rxa2 Bc5 7.Qxh7 Bxf2 8.Qxg7 Bxe1 9.Qxh8 Bxd2
10.Qxg8 Bxc1 11.Qxe8 Bxb2 12.Rxb2 a5 13.Qxe6 fxe6
14.e4 a4 15.e5
```

## Where Black can deviate

| Position | Coverage |
|---|---|
| 6.Rxa2 | [27 terminal strategies](../../bench/swiss/) cover all replies except 6...Bc5. |
| 7.Qxh7 | The [bridge](bridge.cpp) checks 7...Rxh7 and continues after 7...Bxf2. |
| 8.Qxg7 | The same checker replays 8...Bxg1 and 8...Rxh2 from the [bishop archive](../../bench/bishop/). After 8...Bxe1 the next three Black moves in the line are compulsory. |
| 12.Rxb2 | [Twelve of thirteen](../a6/) replies lose without tables. Follow 12...a5. |
| 13.Qxe6 | [14.Rb4 beats 13...Bxe6](../fourteen/). After 13...fxe6 play 14.e4. |
| 14.e4 | [Eleven of twelve](../fourteen/) replies are covered. Follow 14...a4. |
| 15.e5 | [White wins](../fifteen/white/) against every legal response. Five other moves also have verified winning strategies. |

The shorter path through 15.e5 uses 829 distinct strict White table wins after that move. The replay package checks all six move-15 strategies and the preceding move-14 results. Together they touch 14,483 distinct table positions. Each is reached with a fresh clock. The table-dependent proof does not give a distance to victory beyond that frontier. No priority claim is made.

## Reproduce on Linux

```sh
bash proving-c4/qxa2/verify.sh
```

Use Bash, GNU utilities, C++23, Cargo, curl and tar. The script uses the existing JSON verifier, array-board strategy replay and the locked Rust table probe. No GPU is needed. With a populated cache, set ANTICHESS_TABLES to its absolute path. Otherwise allow downloads from [Lichess](https://tablebase.lichess.ovh/tables/antichess/). The two manifests reference 494 distinct files with overlap between downloads. No table files are redistributed. Replay validates moves and coverage independently of search. It assumes the external tables and reader are correct.
