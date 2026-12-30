# Two ninth moves share a decision

White wins against **21 of 26** Black replies after either of these lines.

```text
1.c4 b5 2.cxb5 d6 3.b6 cxb6 4.g4 Bxg4 5.f3 Bxf3 6.Nxf3 g5
7.Nxg5 h5 8.Nxf7 Kxf7
     9.Kf2 Nh6 10.Rg1
     9.Rg1 Nh6 10.Kf2

8  r n . q . b . r
7  p . . . p k . .
6  . p . p . . . n
5  . . . . . . . p
4  . . . . . . . .
3  . . . . . . . .
2  P P . P P K . P
1  R N B Q . B R .
   a b c d e f g h
   Black to move
```

The [9.Kf2 study](../) had four gaps for Black, including 10.Rg1. The five remaining Black choices here are **10...b5, ...Qe8, ...Bg7, ...Rg8 and ...Rh7**. One Black win from this position would defeat the given tenth move in each line. It would leave the other White tenth moves to analyze. White must beat every option to rule out 9...Nh6 as a winning response to either ninth move.

## Replay the shared work

A CUDA search yielded [18 small trees](short). After three additional Black moves White must capture on the g-file. We searched from the position after that capture. The negative sign in the stream record denotes a loss for Black, the side then to move.

| Black | Forced White capture | Verified states | White choices | Maximum plies |
|---|---|---:|---:|---:|
| Kg6 | [Rxg6](f7g6g1g6/verify) | 601,224 | 361,957 | 159 |
| Kg8 | [Rxg8](f7g8g1g8/verify) | 2,809 | 1,320 | 29 |
| Ng8 | [Rxg8](h6g8g1g8/verify) | 62,804 | 29,655 | 101 |

The shared position includes the quiet clock. We still replay both histories. The script independently checks all short trees and graph streams from each path, regenerates every Black reply and checks the three compulsory captures. A history that reintroduces a position from the prefix can invalidate an otherwise legal strategy.

From the repository root on Linux run

```bash
week=bench/deterministic/week
d=$week/bishop/lab/nh6/rg1
t=$(mktemp -d)
bash "$week/build.sh" "$t/week"
bash "$week/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$d/replay.sh" "$t/week" "$t/white" "$t/test"
```

The [offline replay](replay.time) took 2.84 s on a shared GB10 with prebuilt tools. To repeat discovery, set `owner` to a [CUDA service directory](../../../../gpu/) and `WDL` to the local table directories. The [repeat](generate.time) took 19.38 s and recovered 18 trees and three byte-identical graphs. It used the same worker and tables. Both timing files list elapsed and user seconds, peak RSS in KiB and exit status.

```bash
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/bin"
bash "$d/generate.sh" "$t/week" "$t/bin" "$owner" "$t/gen"
```

[Wave one](wave1.tsv) initially requested Black wins. Its desired count is zero. The opposite verdicts were independently replayed and used here. [Wave two](wave2.tsv) and [wave three](wave3.tsv) explored unresolved children. The timings exclude other failed routes. The wider opening remains unresolved.
