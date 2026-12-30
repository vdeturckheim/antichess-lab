# Two rook offers against 27...Rg8

This follows the [four surviving rook recaptures](../rh4/) in **1.c4 c6**. After **25.Rh4 Bh6**, none of the four has a verified outcome here. At each recapture Black has 17 legal moves. White wins after 11 of these 68 history-specific choices. In particular, **27...Rg8** loses against the king on c2 but looks promising against the king on c3. All counts below refer to legal replies at a particular position. They do not estimate how much proof work remains.

## Which rook moves still matter?

Against **26.Kc3 Bxc1 27.Rxc1 Rg8**, Black wins after **27 of 29** White choices. White can offer the h4 rook on g4 or h2. Black must take in both cases.

```text
After 27...Rg8                After 28.Rg4 Rxg4

8  . . k . . . r .            8  . . k . . . . .
7  . . . . p p . n            7  . . . . p p . n
6  . . . . . . . .            6  . . . . . . . .
5  . . . . . . . P            5  . . . . . . . P
4  . . . . . . . R            4  . . . . . . r .
3  . . K . . . p .            3  . . K . . . p .
2  P . . . . . . .            2  P . . . . . . .
1  . . R . . . . .            1  . . R . . . . .
   a b c d e f g h               a b c d e f g h
   White to move                 White to move
```

| Position | White moves proved losing | Unresolved White moves |
|---|---:|---|
| 28.Rg4 Rxg4 | 17/19 | 29.a4, Kc2 |
| 29.a4 Rxa4 | 16/17 | 30.Rh1 |
| 29.Kc2 Ng5 | 15/17 | 30.Ra1, a3 |
| 30.Ra1 Re4 | 17/18 | 31.Re1 |
| 30.a3 Ne6 | 15/16 | 31.Ra1 |
| 31.a4 Rxa4 | 15/15 | None |
| 28.Rh2 gxh2 | 14/19 | 29.a3, a4, Ra1, Kc2, Rg1 |

The four choices **29.a3**, **29.a4**, **29.Ra1** and **29.Kc2** after **28.Rh2 gxh2** each have the same obstruction to **29...f5**. In each case every reply except **30.Rg1** loses. Their boards differ. Each still needs an independent strategy against that rook move.

## A reusable proof with two clocks

After **28.Rg4 Rxg4**, both **29.a4 Rxa4 30.Kc2 Ng5** and **29.Kc2 Ng5 30.a4 Rxa4** reach the board below. The first has two quiet plies, the second zero. Changing only the history would leave an illegal first move. We kept the proof after the common board, changed the incoming Black move and replayed both full histories independently.

```text
8  . . k . . . . .
7  . . . . p p . .
6  . . . . . . . .
5  . . . . . . n P
4  r . . . . . . .
3  . . . . . . p .
2  . . K . . . . .
1  . . R . . . . .
   a b c d e f g h
   White to move
```

The direct search after **29.Kc2 Ng5 30.a4** produced 550,391 tree nodes. The transferred proof has **212,759** nodes, a 61.3% reduction. The [negative test](reject.sh) confirms that the two verifiers reject a copy that retains the old first move.

## When a deeper pilot finishes sooner

After **29.a4 Rxa4 30.Ra1 Rxa1** Black wins. The search used local tables for pruning up to six pieces. We varied how few pieces had to remain before accepting a favorable table exit in the proposed strategy. Each exit still needs completion to a finite proof. Both verifiers then work from ordinary antichess rules and the full history without accessing the tables.

| Cutoff | Pilot, s | Completion and both checks, s | Total, s | Verified states |
|---|---:|---:|---:|---:|
| 5 | 7.11 | stopped after 53.85 s | incomplete | — |
| 4 | 10.97 | 103.53 | 114.50 | 3,344,901 |
| 3 | 13.87 | 1.49 | 15.36 | 85,044 |

On this one position the deeper pilot bought a **7.45×** improvement in measured time to verified proof. Its strategy needed roughly 39 times fewer states. The three- and four-piece runs each finished below their different slot and step caps. The five-piece run hit its 30.5 million step cap. These are individual measurements under shared load on one GB10, with no claim about general cutoff performance. [Raw measurements](pilot.tsv) include the caps, table probes and peak resident memory per stage.

The same three-piece cutoff also closed **29.Kc2 Ng5 30.a3 Ne6 31.a4 Rxa4** directly in 30,630 states, including the difficult **32.Ra1 Rxa1** continuation. A separate 35,611-state proof of that continuation is included. The two solutions use different strategies.

## The other recaptures

Numbering follows the [four exact input histories](../rh4/rooks). Against **...g2**, White loses after 24/27 choices on the first board, 26/29 on the second, 15/17 on the third and 17/19 on the fourth. The unresolved replies all offer a rook on h1 or f1. On the first board, **26.Kc2 Bxc1 27.Rxc1 g2 28.Rf1** forces a promotion by capture on f1. White wins against promotion to queen, rook, bishop or knight. **28...gxf1=K** is the only remaining candidate for Black. Eight of 21 White replies then lose.

## Reproduction

The [groups](groups) file lists the root number, history suffix, number of legal White moves and number proved losing. [Gaps](gaps) lists every uncovered reply for those groups in the same order. These nested positions overlap. A DAG proving that White loses also certifies the immediately preceding Black choice. Multiple witnesses to the same result count once.

The release contains 316 independently checked finite trees, including the transfer, and four DAGs over three distinct histories. The 295 Black wins and 21 White wins in [verified.tsv](verified.tsv) all have side-to-move sign +1. All DAGs have sign −1 at White-to-move positions. Replay took 22.48 seconds on the test machine.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/replay.sh" "$t/week" "$t/offline"
bash "$d/reject.sh" "$t/week" "$t/negative"
```

[Search results](search.tsv) cover the finite discovery runs chosen for this package, including the full 68-move screen and the direct control. `screen` marks exploratory runs whose trees were omitted. `control` is checked during regeneration. The 120 runs used 752,598,905 expansions and 166.923 summed search seconds. A serial rerun reproduced the selected tree bytes, search counts and control size in 157.25 seconds.

```bash
bash "$w/alternatives/d5/build.sh" "$t/week/jobs" "$t/tools"
bash "$d/discover.sh" "$t/tools/split" "$t/week" "$t/regenerated"
```

Optional DAG regeneration requires [the pilot](../../../../../../../recovery/strike/ten-g3/pilot/) and local antichess tables. Set `WDL` to colon-separated absolute directories before running. Missing material or a different collection can change the proposed plan. No download is attempted. Omit `FRESH=1` to use the included plans.

```bash
p=$w/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
for name in rook later parent cut4;do
    FRESH=1 bash "$d/guide.sh" "$p" "$t/pilot" "$name" "$t/$name"
done
```
