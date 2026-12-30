# Which rook defenses survive 26.Rf4?

After **26.Rf4 Bxf4 27.Kc2** or **27.Kc3 Bxc1 28.Rxc1**, Black can advance the g-pawn to g2. In the [earlier screen](../../../../), only the rook offers Rf1 and Rh1 remained open against that defense. We tested five alternatives and still found more open replies to each. This comparison counts replies after a bounded search. It does not establish that ...g2 is best.

| Black move | White replies proved losing with king on c2 | With king on c3 |
|---|---:|---:|
| 28...Rg8, Rf8 or Re8 | 12/17 each | 12/19 each |
| 28...e6 or f5 | 11/17 each | 12/19 each |

These ten tests added 118 full-history Black wins and left [62 uncovered histories](open.keys). The [154 checked trees](verified.tsv) also include 36 deeper wins in the lines after 28...g2. Each count refers to a particular history. Shared positions appear more than once.

## A local refutation in the king promotion line

Black wins after **26.Rf4 Bxf4 27.Kc3 Bxc1 28.Rxc1 g2 29.Rf1 gxf1=K 30.h6** with **30...Rg8**. Black has two non-royal kings. This is a result for one White continuation. Other replies to the promotion remain open.

```text
After 30.h6                After 31.Kd4

8  . . k . . . . r         8  . . k . . . r .
7  . . . . p p . n         7  . . . . p p . n
6  . . . . . . . P         6  . . . . . . . P
5  . . . . . . . .         5  . . . . . . . .
4  . . . . . . . .         4  . . . K . . . .
3  . . K . . . . .         3  . . . . . . . .
2  P . . . . . . .         2  P . . . . . . .
1  . . . . . k . .         1  . . . . . k . .
   a b c d e f g h             a b c d e f g h
```

Nine White moves after 30...Rg8 lost in the split search. Against **31.Kd4**, a three-piece pilot found a [244-state win](last.sign) starting with **31...e5**. Combining it with the nine trees gives a [2,367-state proof](root.sign) for 30.h6, 44 plies at most. A separate [direct strategy](direct.sign) for 30.h6 uses 6,367 states and reaches 48 plies. Both were checked from the full opening history. The two recaptures and 26.Rf4 remain unresolved.

## Replay and measurements

Run from the repository root on Linux with Bash, C++23, zstd and the standard week dependencies. Both checks are offline.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/kc2/rook4
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/replay.sh" "$t/week" "$t/checked"
```

[Split](screen.tsv) and [pilot](guide.tsv) suffixes start after 26...Bxf4. Split used `WDL_PIECES=0 split HISTORY black SLOTS 14 4 1 GAPS`. The selected 56 runs took 61.08 summed wall seconds. The three-piece pilots used profile 13, scale 4, six-piece pruning and Black to move. The [stored final branch](last.plan) and [direct proposal](direct.plan.zst) were completed with a 10.5M step cap and depth 14. [Completion](complete.tsv) includes both checks. The [fresh replay](replay.time) lists wall and user seconds, then peak KiB. Other exploratory runs, including unsuccessful searches with four- and six-piece exits, are outside these timing totals.
