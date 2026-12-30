# Two capture orders against 3.f4

After **1.c4 b5 2.cxb5 d6 3.f4**, Black can reach the same position by either of these sequences. Both White captures are compulsory in each line.

* 3...g5 4.fxg5 Nc6 5.bxc6 e6
* 3...Nc6 4.bxc6 g5 5.fxg5 e6

```text
8  r . b q k b n r
7  p . p . . p . p
6  . . P p p . . .
5  . . . . . . P .
4  . . . . . . . .
3  . . . . . . . .
2  P P . P P . P P
1  R N B Q K B N R
   a b c d e f g h
White to move
```

**Black wins against 18 of 21 legal moves.** Both verifiers checked the strategies with both histories. Each order has 305,084 states summed over the 18 separate certificates. The solutions after transposition count once. The three open moves can still change the result of this plan. Even if this plan fails, Black has other choices on move three.

## Where the proof stops

The [four missing histories](open) below are sufficient to complete this particular Black strategy if Black can win each of them. The joining tool regenerated all White moves on the way to these positions and checked the other branches. No upper bound on the work below a missing history follows from their count.

| White choice | Continuation in this strategy | Last White move still to answer |
|---|---|---|
| 6.b4 | Qxg5 7.Qa4 Qxg2 8.Bxg2 a5 9.bxa5 Rxa5 10.Qxa5 d5 11.Bxd5 exd5 | 12.Qxc7 or 12.Qxd5 |
| 6.Kf2 | Qxg5 7.Qc2 Qxd2 8.Bxd2 a6 9.Qxh7 Rxh7 10.Bh6 Rxh6 11.Nh3 Rxh3 | 12.gxh3 |
| 6.e4 | Qxg5 7.Qg4 Qxd2 8.Kxd2 Ba6 9.Bxa6 Rc8 10.Bxc8 Nh6 11.Bxe6 fxe6 | 12.Qxe6 |

## What happened below each gap

* After [12.Qxc7 d4](qc7/), 13.Qxc8 loses. Black covers ten of seventeen White moves after 13.Qxf7 Kxf7. The [alternative 10...Nf6](knight/) merges two capture orders, with only 14.c7 left. After the forced capture, eight of seventeen moves still need answers.
* After [12.Qxd5 Nh6](qd5/) both recaptures on f7 remain possible. Two later king moves each beat 19 of 20 White replies. **Both lose** to [16.Ng5](qd5/ng5/), which required a 5,044,692-state White strategy. The 15...Be7 plan remains open.
* After [12.gxh3](kf2/), two approaches leave one reply each to examine. Black still needs to beat 16.Nb1 in the bishop line or 13.e4 in the knight line.
* After [12.Qxe6 Nf5 13.Qxf5](e4/), nine of thirteen Black replies lose. The rook plan has a second reversal. After 15...Rxd2 16.Qxd6 Bxd6 17.Nxd2 Bxh2 18.Rxh2 a5, 24 of the 25 replies lose for White. The exception, 19.a3, wins.

These are selected lines from a search concentrating on promising Black moves. The fraction of White moves defeated measures coverage of a specific plan. It cannot estimate the probability that the plan succeeds.

## Independent replay

Run from the repository root on Linux with the dependencies of the [weekly experiment](../../).

```bash
w=bench/deterministic/week
d=$w/armsprint/f4
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/replay.sh" "$t/week" "$t/replay"

# Optional deeper studies
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
for study in knight qc7 qd5; do
    bash "$d/$study/replay.sh" "$t/week" "$t/$study"
done
for study in kf2 e4 qd5/ng5; do
    bash "$d/$study/replay.sh" "$t/week" "$t/white" "$t/${study##*/}"
done
bash "$d/kf2/late.sh" "$t/week" "$t/late"
```

The first replay script checks 192 component trees, regenerates the 21 legal replies, checks all four omissions from 3.f4, joins the solved roots and compares both independent DAG checkers against [the expected results](verified). It repeats these steps from the other capture order. Replay took [7.30 seconds](replay.time) on a Linux GB10 worker. The remaining fields are user seconds, maximum resident KiB and exit status.

## Search record

[The 36 searches](splits.csv) expanded 664,677,248 nodes in 178.126 summed search seconds. The columns are group, full history key, expansions, occupied slots, extracted trees, pending histories and search seconds. Time excludes verification and sums parallel work. The archive keeps the final strategy components. Later searches replace incomplete earlier plans.

| Group | Positions | Slot limit per search | Profile | Scale |
|---|---:|---:|---:|---:|
| fe6 | 21 | 4,800,000 | 13 | 4 |
| feplus | 6 | 39,200,000 | 14 | 0 |
| step8 | 5 | 51,000,000 | 13 | 4 |
| step10 | 4 | 65,000,000 | 14 | 0 |

To repeat an individual search, build the prefix-aware splitter and substitute a row's key and the corresponding parameters.

```bash
bash "$w/routes/merge/nf3/next/build.sh" "$t/week" "$t/bin"
key=$(head -1 "$d/splits.csv" | cut -d, -f2)
"$t/bin/split" "$key" black 4800000 13 4 4 "$t/pending" >"$t/trees"
```
