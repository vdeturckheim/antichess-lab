# White can survive 19...Ng4

The route starts **1.c4 c6** and follows the [15...a6 branch](../../../) through 17.Bxa6 Nf6 18.Bc8 Kxc8 19.Nh3. Two White safety results now follow from the same endgame.

* **19...Ng4** has a full answer starting with 20.fxg4. The strategy covers all 13 replies, including 20...e5 21.Rh2, and all 14 answers to that rook move.
* **19...Ne4 20.fxe4 e5 21.Rh2 f5** has a full answer starting with 22.exf5. Black has other choices on move 21. This second result covers only the f5 branch.

These are **non-loss certificates**. They allow repeated play. They establish neither a White win nor an exact draw. White has wins against [15 of 18 replies to 19.Nh3](../../) and can now avoid defeat against one more under the a6 history. The other two replies, 19...Ne4 and 19...Ne8, remain unresolved here. Neither 19.Nh3 nor 1.c4 is settled.

## Where the two histories meet

```text
19...Ng4 20.fxg4 e5 21.Rh2 f5 22.gxf5 e6
19...Ne4 20.fxe4 e5 21.Rh2 f5 22.exf5 e6

8  . . k . . b . r
7  . . . . . . . p
6  . . . . p . . .
5  . . . . p P . .
4  . . . . . . . P
3  . . . . . . . N
2  P . . K . . P R
1  R . B . . . . .
   a b c d e f g h   White to move
```

[The earlier analysis](../../shared/) supplied 32 verified finite White wins. In the remaining line 23.fxe6 Ba3 24.Bxa3 Rf8 25.Bxf8, Black could use either **25...Kb7** or **25...Kb8**. White plays 26.Nf4 exf4 27.g3 fxg3 28.Bc5 gxh2 29.Bg1. The five promotions on g1 all allow 30.Rxg1.

[The king policy](../../king/forest/) covers every move of the black king at move 30. The [guarded cycle experiment](../guard/) covers 30...h6. The last gap in each king line was **30...h5**.

```text
  25...Kb7 line              25...Kb8 line
8 . . . . . . . .          8 . k . . . . . .
7 . k . . . . . .          7 . . . . . . . .
6 . . . . P . . .          6 . . . . P . . .
5 . . . . . . . p          5 . . . . . . . p
4 . . . . . . . P          4 . . . . . . . P
3 . . . . . . . .          3 . . . . . . . .
2 P . . K . . . .          2 P . . K . . . .
1 . . . . . . R .          1 . . . . . . R .
  a b c d e f g h            a b c d e f g h
  31.Rg4 hxg4 32.e7          31.a4 K~ 32.Rg4 hxg4
```

The b7 strategy immediately offers the rook. With the king on b8, White advances the a-pawn first. Black must then move the king to a7, a8, b7, c7 or c8. White offers the rook in all five cases. These moves are sufficient for safety. Other White choices may work too.

## What the checkers verify

The two independent policy verifiers replay each legal Black response from the initial position. They accept a cycle only inside a closed strategy with no losing White terminal. They do not use a proposed outcome, table label or machine evaluation as a leaf. A separate [join](connect.cpp), compiled with both rules engines, checks exactly one White continuation and the full legal Black move set between checked leaves. Removing one boundary must make each join fail.

| Response to 30.Rxg1 | Full histories per knight route | Policy states | Black moves checked |
|---|---:|---:|---:|
| King move | 65 | 3,469,765 | 9,812,010 |
| 30...h6 | 10 | 4,772,246 | 13,417,985 |
| 30...h5 after 25...Kb7 | 5 | 2,255,838 | 6,795,307 |
| 30...h5 after 25...Kb8 | 5 | 5,049,721 | 13,864,466 |

These are 85 histories reaching 13 move-30 boards. The policies can overlap at later boards. No sum of their state counts represents unique positions. Each knight route is replayed from its own full history.

## Search costs and failed attempts

After 25...Kb7, an initial 30...h5 safety proposal handing off at five pieces exceeded 66 million states. The [guarded planner](../guard/) instead held the search to four pieces. It exhausted 80.7 million DFPN slots before a larger run with 217 million slots reached a candidate at 167,944,746 used. For the b8 route we split 31.a4 by the king's destination. The largest, 31...Kb7, needed 54,942,056 slots after a failed 21.5 million attempt. These budgets are search limits. They say nothing by themselves about who wins.

| Route | DFPN expansions | Seed time | Policy completion | Mailbox | Bitboard |
|---|---:|---:|---:|---:|---:|
| b7 | 74,215,232 | 181.95 s | 11.72 s | 4.49 s | 3.75 s |
| b8 | 41,403,108 | 89.34 s | 29.19 s | 9.17 s | 7.94 s |

The [six selected searches](plans.tsv) and [completion and replay timings](measurements.tsv) used one CPU thread per command on a shared GB10. These exclude compilation, discarded attempts and replay of the surrounding proofs. Peak measured RSS was 6,041,728 KiB. The independent checks in this table used the bishop promotion. The offline scripts below cover all five promotions.

The [complete offline replays](replay.tsv) took 122.18 seconds for [19...Ng4](ng4.stats) and 105.10 seconds for [the Ne4 route through 21...f5](ne4.stats). In the Ng4 replay, 56 compact wins, twelve winning graphs and 85 safety histories give the 153 leaves. Both joins cover 89 White choices and 241 Black responses above those leaves.

## Reproduce without external tables

Run from the repository root on Linux. The first two scripts check the full 19...Ng4 and 21...f5 results independently. The last one is a shorter test of just the two king lines in the Ne4 history.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/pawns/closure
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$d/../../king/forest/build.sh" "$t/forest"
bash "$d/build.sh" "$t/join"
bash "$d/ng4.sh" "$t/week" "$t/forest" "$t/join" "$t/white" "$t/ng4"
bash "$d/rise.sh" "$t/week" "$t/forest" "$t/join" "$t/white" "$t/ne4"
bash "$d/replay.sh" "$t/week" "$t/forest" "$t/join" "$t/king"
```

## Optional regeneration

Set `WDL` as in the [pilot guide](../../../../../../../../recovery/strike/ten-g3/pilot/). The six DFPN runs create candidate routes only. The [indexed proposer](../scout/) completes them. The script compares each new move stream with its saved certificate and requires both final checks. Table coverage may affect byte reproduction.

```bash
p=$w/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
bash "$p/build-policy.sh" "$t/policy"
bash "$d/regenerate.sh" "$t/week" "$t/pilot" "$t/policy" "$t/rebuilt"
```
