# A shared answer to three king moves

**After 28.Rh2 gxh2 29.Kc2, Black wins with 29...f5.** This is a local result on the [1.c4 c6 line](../../../). The [certificate](strategy.zst) covers all 17 White replies. Two full-history checkers agreed on [2,746,865 distinct states, 1,718,224 Black choices and a maximum of 164 plies](sign).

The difficult continuation was **30.Rg1 hxg1=B**. Here White has eleven replies. Four were already known, and the [29.a3 study](../a3) transferred two more by swapping a king move with a pawn move. This left five king moves.

```text
After 29.Kc2              After 30...hxg1=B        After 31.Kb2 Ng5

8  . . k . . . r .       8  . . k . . . r .       8  . . k . . . r .
7  . . . . p p . n       7  . . . . p . . n       7  . . . . p . . .
6  . . . . . . . .       6  . . . . . . . .       6  . . . . . . . .
5  . . . . . . . P       5  . . . . . p . P       5  . . . . . p n P
4  . . . . . . . .       4  . . . . . . . .       4  . . . . . . . .
3  . . . . . . . .       3  . . . . . . . .       3  . . . . . . . .
2  P . K . . . . p       2  P . K . . . . .       2  P K . . . . . .
1  . . R . . . . .       1  . . . . . . b .       1  . . . . . . b .
   a b c d e f g h          a b c d e f g h          a b c d e f g h
```

| White move | Verified reply | Unrestricted pilot, 60M slots | Slots used by successful proposal |
|---|---|---|---:|
| 31.Kb1 | Ng5 | Open | 40,850,790 |
| 31.Kb2 | Ng5 | Open | 20,137,254 |
| 31.Kb3 | Ng5 | Open | 17,006,034 |
| 31.Kc1 | Bd4 | Solved to proposed exits | 32,239,257 |
| 31.Kd1 | Rg3 | Solved to proposed exits | 18,287,958 |

Preselecting **...Ng5** on the three b-file positions worked even though unrestricted pilot search exhausted its budget. The three successful searches used 77,994,078 slots in total. The three earlier attempts exhausted 180 million. Neither total includes turning the endgame proposals into explicit proofs. The [individual proofs](winners.tsv) were completed and checked before joining. They overlap heavily, so their state counts cannot be added to size the parent proof.

**A move suggestion and a transferable proof are different.** The knight move came from related positions with the pawn on a3. Here its new uses each required search. In contrast, the [transfer test](transfer.sh) uses the exact same strategy under three other histories after extracting the relevant boards from the Kc2 proof.

* **29.Rg1 hxg1=B 30.Kc2 f5** reaches the board after 29.Kc2 f5 30.Rg1 hxg1=B. A recorded f6 en passant target is inert because White has no adjacent pawn. All eleven legal moves agree. Both engines checked the new history.
* **29.Ra1 f5 30.Rg1 hxg1=B 31.Kb2** and **31.Kb3** reach the same two boards as their counterparts under 29.Kc2. The [replays](transfer.tsv) give two more wins against the other rook move. See the [Ra1 follow-up](ra1).

## Offline replay

From the repository root on Linux with Bash, zstd and the week build dependencies. No network or endgame files are required for these checks.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/kc2
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/replay.sh" "$t/week" "$t/root"
bash "$d/transfer.sh" "$t/week" "$t/swapped" >"$t/transfers"
cmp "$t/transfers" "$d/transfer.tsv"
```

The [search measurements](search.tsv) use move suffixes starting at 30...hxg1=B. The native pilot uses profile 13, scale 4, four-piece exits and six-piece pruning. A preliminary [split screen](screens.tsv) used `WDL_PIECES=0 split HISTORY SIDE CAP 14 4 1 GAPS`. Its tree counts are search outputs only. No screen or table entry certifies a result. The five accepted proposals were [completed](complete.tsv) at depth 14 with a 42M-step cap. Each total there includes completion and both independent checks. Separate times cover [assembly](join.time), [offline replay](replay.time) and [transfers](transfer.time), each reporting wall seconds, user seconds and peak KiB on a shared GB10 CPU. They exclude earlier searches.

## Optional reconstruction

With antichess tables already installed, export their colon-separated absolute directories as `WDL`. The [discovery script](discover.sh) repeats only the five successful searches. The experimental descendant selector was inactive in the first five trials. The other searches logged root statistics. Neither change affects the resulting move selection. Set `RECORDED=1` to skip these searches and use the [stored proposals](plans.zst). Completion still requires local tables. The exact paths may vary with table availability or guide versions.

```bash
bash "$w/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/discover.sh" "$w" "$t/pilot" "$t/five"
bash "$d/join.sh" "$t/week" "$t/five" "$t/rebuilt"
```
