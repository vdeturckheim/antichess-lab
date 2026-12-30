# One rook recapture rules out two Black wins

**White can avoid defeat against both 7...Qc7 and 7...Qc8** in this variation of 1.c4. Both independent move generators and both policy verifiers agree. We have no proof that White can force a win here.

```text
1.c4 b5 2.cxb5 d6 3.b6 cxb6 4.g4 Bxg4 5.f3 Bxf3 6.Nxf3 g5 7.Nxg5
```

The [earlier study](../) found White wins against 13 of the 21 replies. The two additional bounds leave **7...b5, ...Nd7, ...Kd7, ...f6, ...h5 and ...h6** open. The [full 3.b6 plan](../../) has other obligations before move seven. The 1.c4 result is still unknown.

## The change at move 18

Start with either Black queen move. The following line illustrates 7...Qc7. On move nine Black can take on h2 first, with White recapturing each time. These two choices give four full histories at the same board.

```text
7...Qc7 8.Nxh7 Rxh7 9.Na3 Qxc1 10.Rxc1 Rxh2 11.Rxh2 Nc6
12.Rxc6 Rd8 13.Rxb6 axb6 14.e3 b5 15.Nxb5 Rb8 16.Nxd6 Rxb2
17.Nxf7 Rxd2
```

The earlier 18.Kxd2 strategy had two unresolved nine-piece positions. Here play **18.Rxd2 Kxf7 19.a3**. There are White wins against ten of eleven replies, leaving 19...Ke6. After **20.Kf2**, eight short proofs and two larger graphs beat ten of eleven replies.

```text
Before 18.Rxd2            After 20.Kf2              After 22...Bxd6
8 . . . . k b n .         8 . . . . . b n .         8 . . . . . . n .
7 . . . . p N . .         7 . . . . p . . .         7 . . . . . . . .
6 . . . . . . . .         6 . . . . k . . .         6 . . . b . . . .
5 . . . . . . . .         5 . . . . . . . .         5 . . . . . . . .
4 . . . . . . . .         4 . . . . . . . .         4 . . . . . . . .
3 . . . . P . . .         3 P . . . P . . .         3 P . . . P . . .
2 P . . r . . . R         2 . . . R . K . .         2 . . . . . K . .
1 . . . Q K B . .         1 . . . Q . B . .         1 . . . . . B . .
  a b c d e f g h           a b c d e f g h           a b c d e f g h
  White to move             Black to move             White to move
```

| Black response | What we can verify | Distinct states | Maximum plies |
|---|---|---:|---:|
| 20...Kd5 | [White wins](d5/verify) | 8,914 | 70 |
| 20...Kf7 | [White wins](f7/verify) | 429,760 | 106 |
| 20...Kd6 | White can stay safe after the next four forced captures | 756 after 22...Bxd6 | Cycles allowed |

After **20...Kd6 21.Rxd6 exd6 22.Qxd6 Bxd6**, White plays **23.Bc4**. Both captures in **23...Bxa3 24.Bxg8** are compulsory. Black has just a light-square bishop. The White bishop is on a dark square. The [450-byte policy](safety/policy) keeps White safe even with stalemate counting as victory. Both checkers examine all 2,076 Black moves in the reachable graph. Repetition and the quiet clock can end the game drawn without invalidating a non-loss guarantee.

The [Lichess tablebase](https://tablebase.lichess.ovh/antichess?fen=6n1%2F8%2F3b4%2F8%2F8%2FP3P3%2F5K2%2F5B2%20w%20-%20-%200%2023) returned draw after 22...Bxd6 and for all 15 moves there. Our verified bound needs no table files or network. Even the exact value of this endpoint would leave earlier White alternatives open.

## How the branches fit together

[cover.cpp](cover.cpp) starts independently from each queen move. At each White decision it requires a single legal choice. At Black decisions it lists every legal alternative to the supplied paths. Two independent implementations must give exactly the same requirements. The [replay](replay.sh) proves each remaining requirement by one of three methods.

* The 322 short trees have 18,442 replay nodes across all histories. For the moves after the transposition the script reuses [ten](a3) and [eight](kf2) short trees under all four prefixes. Earlier trees come from the previous archive.
* The two winning streams are each replayed at four full histories. Both checkers verify the side, counts and height in each context. The 20...Kd5 plan initially left ten unresolved decisions. Increasing reset depth from 14 to 28 and resuming the unfinished stream closed all ten.
* The safety stream is replayed separately at the four six-piece endpoints. Every opponent edge must be covered. This guarantee propagates up to the two roots as **White non-loss only**.

## Reproduce

Use Linux and the [week dependencies](../../../) with zstd, gzip and a C++23 compiler. From the repository root run

```bash
week=bench/deterministic/week
d=$week/bishop/lab/rook
t=$(mktemp -d)
bash "$week/build.sh" "$t/w"
bash "$week/recovery/pawn/nh4/build.sh" "$t/w" "$t/white"
bash "$d/replay.sh" "$t/w" "$t/white" "$t/replay" |cmp - "$d/results"
```

The [timed replay](replay.time) includes compiling the two coverage checkers and two policy checkers with week and White tools already built. It took 7.39 s with 194,560 KiB peak RSS on a shared GB10. This is verification time. The original search covered many discarded lines.

For discovery use the [pilot tools](../../../recovery/strike/ten-g3/pilot/) with an absolute local table list in `WDL` and a [resident GPU worker](../../../gpu/) in `owner`. No third-party tables are bundled.

```bash
p=$week/recovery/strike/ten-g3/pilot
PILOT_CACHE=1 bash "$p/build.sh" "$t/bin"
bash "$p/build-policy.sh" "$t/policy"
bash "$d/generate.sh" trees "$t/w" "$owner" "$t/trees"
for part in d5 f7 safety;do
  bash "$d/generate.sh" "$part" "$t/bin" "$t/policy" "$t/$part"
done
```

The targeted CUDA rerun recovered all 18 short wins. The original broader batches are in [a3.tsv](a3.tsv) and [kf2.tsv](kf2.tsv). The two streams and safety policy regenerated byte for byte using their original table sets on workers 0, 2 and 0 respectively. Different local table coverage may change a search. The stored time rows give elapsed seconds, user seconds, peak KiB and exit status for CPU jobs, and elapsed seconds and peak KiB for safety. A deferred completion exits with status 3.

Run `bash "$d/test.sh" "$t/w" "$t/white" "$t/test"` for a complete replay and six negative controls. Both implementations rejected a truncated policy, an out-of-range move and the wrong graph.
