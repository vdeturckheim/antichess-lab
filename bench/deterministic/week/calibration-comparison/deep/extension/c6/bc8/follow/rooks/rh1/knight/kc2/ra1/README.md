# The other rook route

After **28.Rh2 gxh2 29.Ra1**, Black wins with **29...f5**. Two independent verifiers accepted the [complete strategy](strategy.zst) on the [full history](sign) with 3,006,232 distinct states, 1,880,993 Black choices and a maximum of 200 plies. Together with [29.Kc2](../), this gives **18 of 19** White replies after 28...gxh2 at this checkpoint. The remaining move is 29.Rg1.

```text
After 29.Ra1              After 30...hxg1=B        After 31.Kb4 Ng5

8  . . k . . . r .       8  . . k . . . r .       8  . . k . . . r .
7  . . . . p p . n       7  . . . . p . . n       7  . . . . p . . .
6  . . . . . . . .       6  . . . . . . . .       6  . . . . . . . .
5  . . . . . . . P       5  . . . . . p . P       5  . . . . . p n P
4  . . . . . . . .       4  . . . . . . . .       4  . K . . . . . .
3  . . K . . . . .       3  . . K . . . . .       3  . . . . . . . .
2  P . . . . . . p       2  P . . . . . . .       2  P . . . . . . .
1  R . . . . . . .       1  . . . . . . b .       1  . . . . . . b .
   a b c d e f g h          a b c d e f g h          a b c d e f g h
```

The [earlier work](../../../../) supplied Black wins against 17 replies, leaving **30.Rg1 hxg1=B**. The resulting position has eleven legal White moves. The [previous package](../../last/) covered six with short trees and a seventh with 31.Kd4 Bxd4. For 31.Kb2 and 31.Kb3, [two transfers](../transfer.tsv) passed after substituting their full histories. That left only **31.Kb4 and 31.Kc2**.

Black wins both with **31...Ng5**. The [two local searches](search.tsv) preselected this move, then generated four-piece proposals under the settings of the [Kc2 study](../). Suffixes here begin after 30...hxg1=B. The [completed children](winners.tsv) each took more time to [finish and check](complete.tsv) than to discover. In the [29.a3 study](../../a3/), moving the a-pawn to a3 instead changes the outcome of the otherwise similar Kb4 Ng5 continuation. A successful move from a sibling position needs a fresh proof in the changed position.

## Offline verification

Run on Linux from the repository root. No network or tables are required.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/kc2
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/ra1/replay.sh" "$t/week" "$t/root"
```

To reconstruct the join, supply local antichess tables through `WDL`. Use `RECORDED=1` for the second command to load [archived proposals](plans.zst) while still completing them with the tables. The [join](join.time) and [fresh replay](replay.time) measurements give elapsed seconds, user seconds and peak KiB. These single-run measurements on a shared GB10 exclude the cost of the earlier searches.

```bash
bash "$w/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/ra1/discover.sh" "$w" "$t/pilot" "$t/pair"
bash "$d/transfer.sh" "$t/week" "$t/swapped"
bash "$d/ra1/join.sh" "$t/week" "$t/swapped" "$t/pair" "$t/rebuilt"
```
