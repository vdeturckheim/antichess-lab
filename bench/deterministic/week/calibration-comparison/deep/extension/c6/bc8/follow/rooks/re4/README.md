# 30...Re4 completes the proof after 29...Ng5

**Black wins after 29.Kc2 Ng5** in the [1.c4 c6 rook line](../../rh4/). All 17 legal White moves are covered by one independently verified strategy. The last was **30.Ra1**, where Black plays **30...Re4**. The earlier **29.a4 Rxa4 30.Rh1** branch remains open, as do the four earlier rook recaptures.

Starting with the [second rook recapture](../../rh4/rooks), follow **27...Rg8 28.Rg4 Rxg4 29.Kc2 Ng5** to reach the board on the left.

```text
After 29...Ng5                After 30.Ra1 Re4             After 31.Re1 Rxe1

8  . . k . . . . .            8  . . k . . . . .           8  . . k . . . . .
7  . . . . p p . .            7  . . . . p p . .           7  . . . . p p . .
6  . . . . . . . .            6  . . . . . . . .           6  . . . . . . . .
5  . . . . . . n P            5  . . . . . . n P           5  . . . . . . n P
4  . . . . . . r .            4  . . . . r . . .           4  . . . . . . . .
3  . . . . . . p .            3  . . . . . . p .           3  . . . . . . p .
2  P . K . . . . .            2  P . K . . . . .           2  P . K . . . . .
1  . . R . . . . .            1  R . . . . . . .           1  . . . . r . . .
   a b c d e f g h               a b c d e f g h              a b c d e f g h
   White to move                 White to move                White to move
```

## Three missing replies

Against **30...Re4**, only **31.Re1** remained open. Black must take that rook. The [first effort](../ra1/) then covered eight of eleven White replies. The new searches used the same profile 14 at scale 0, allowing four pieces at a proposed exit and probing up to six for pruning. Each had a cap of 135 million slots.

| White reply | Selected Black continuation | Expansions | Pilot wall time |
|---|---|---:|---:|
| 32.Kb2 | 32...Nf3 | 31,661,658 | 15.41 s |
| 32.Kb3 | 32...Ne6 | 38,980,834 | 19.23 s |
| 32.h6 | 32...Nf3 | 47,558,552 | 22.51 s |

The [three pilots](pilot.tsv) contributed 6,322 paths to an 11,289-path plan. The completer retained the first proposed move where different branches met. It then searched for an irreversible move when table distance guidance was insufficient. Instead of spending the whole budget at the first difficult position, the first two passes recorded unresolved choices and kept exploring siblings. Each subsequent pass reused earlier moves from the start of the history.

| Reset search depth | Unresolved choices | States visited | Completion time |
|---:|---:|---:|---:|
| 6 | 214 | 4,559,736 | 72.99 s |
| 28 | 44 | 4,782,391 | 7.56 s |
| 99 | 0 | 4,811,699 | 10.49 s |

The first two passes supplied hints only. After the third, independent array and bitboard verifiers replayed the full history and every legal White reply without table access. The [three passes](passes.tsv) plus both checks and the new pilots took **184.53 summed seconds**, excluding prior discoveries and conversion of the earlier trees. These are individual timings on a shared GB10.

## Joining the parent

The earlier [rook study](../) supplied fifteen other winning trees and [30.a3 Ne6](../rf4/) supplied another winning strategy. When combining the certificates, the joiner can reuse a shorter winning continuation from another branch at a shared board. Both verifiers replayed the new graph from **29...Ng5**, including its own history and quiet clock.

| Verified root | Losing White replies | Distinct states | Black choices | Longest line |
|---|---:|---:|---:|---:|
| [30...Re4](sign) | 18/18 | 4,811,699 | 3,026,525 | 213 plies |
| [29...Ng5](parent.sign) | 17/17 | 4,728,689 | 2,971,696 | 215 plies |

The larger position has a verified proof with 83,010 fewer states. The [parent](join.tsv) took 21.07 seconds to join and 5.62 and 31.55 seconds to verify. No minimality is claimed.

## Reproduce offline

Build from the checkout root on Linux. The first command after the build checks the archived strategy and all 17 branches. The second assembles one parent certificate from those checked files, verifies it in both engines and compares its digest. These checks require no endgame tables.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks/re4
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/replay.sh" "$t/week" "$t/replay"
bash "$d/join.sh" "$t/week" "$t/replay" "$t/parent"
```

For optional regeneration, build the native [pilot and packed completer](../../../../../../../../recovery/strike/ten-g3/pilot/). Set `WDL` to colon-separated absolute directories of compatible local antichess tables. No files are downloaded. The default command starts with the archived proposal. Prefix the last command with `FRESH=1` to redo the three searches while retaining the earlier branches.

```bash
p=$w/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
bash "$d/regenerate.sh" "$t/pilot" "$t/search"
```
