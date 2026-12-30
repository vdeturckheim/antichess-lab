# Three White wins after 18.Bf1

In the [1...c6 line](../../../../../../calibration-comparison/deep/extension/c6/bxa6/) White beats **18...Ng8, 18...Kd6 and 18...Kc6** in the following position.

```text
1.c4 c6 2.Nc3 b5 3.Nxb5 cxb5 4.cxb5 Qa5 5.Rb1 Qxd2
6.Kxd2 Ba6 7.bxa6 Nxa6 8.Ra1 Nc7 9.b4 g5 10.Qb3 Ne6
11.Qxe6 dxe6 12.f4 gxf4 13.h4 Kd7 14.b5 f3 15.exf3 a6
16.bxa6 Rxa6 17.Bxa6 Nf6 18.Bf1
```

After **15...a5**, 16.bxa6 captures en passant. The same strategies passed independent array and bitboard replay from both full histories. The [six verification rows](all.tsv) represent three strategies. These results leave other Black replies to 18.Bf1 open.

| Reply | States | White choices | Maximum remaining plies | Search |
|---|---:|---:|---:|---|
| Ng8 | 142,465 | 75,601 | 116 | 111 jobs from 4,544 paths |
| Kd6 | 92,188 | 51,310 | 114 | 44 jobs from 1,848 paths |
| Kc6 | 58,690 | 32,766 | 104 | Direct three-piece exit |

The [partitioner](../) used a limit of 435 lines on [Ng8](alt0.zst) and [Kd6](alt2.zst). The slowest of four workers took 14.04 s and 17.09 s respectively. These exclude planning, collection and final replay. The [direct search](kc6.request) took 3.20 s including checks. The [two-history timing](both.time) includes partitioner compilation. The earlier [timing](time) covers the first two replies on one history only.

Use the [offline instructions](../#reproduce-on-linux) to check all six rows. Repeat the searches with the worker script, side `white` and either `jobs0` or `jobs2`. The rank archives concatenate the verified streams in the order of each index. For Kc6, use the pilot run script with the key and arguments on the first line of `kc6.request`, inserting a new output directory after the key. Set `PILOT_SIDE=white`, `PILOT_SIGN=1`, `PILOT_PRUNE=5`, `PILOT_RESET_DEPTH=14` and `PILOT_DEFER_MISSING=1`.
