# Four rook recaptures after 25...Bh6

In the [1.c4 c6 line](../a3/) after **22.h5 e5 23.f4 exf4 24.g3 fxg3 25.Rh4**, White is safe against **25...g2**. The remaining answer **25...Bh6** is riskier. Black wins after **19 of the 22 legal White moves**. The [surviving choices](next) are **26.Kc2**, **26.Kc3** and **26.Rf4**.

```text
After 25...Bh6                 After 26.Kc2 Bxc1 27.Rxc1

8  . . k . . . . r             8  . . k . . . . r
7  . . . . p p . n             7  . . . . p p . n
6  . . . . . . . b             6  . . . . . . . .
5  . . . . . . . P             5  . . . . . . . P
4  . . . . . . . R             4  . . . . . . . R
3  . . . . . . p .             3  . . . . . . p .
2  P . . K . . . .             2  P . K . . . . .
1  R . B . . . . .             1  . . R . . . . .
   a b c d e f g h                a b c d e f g h
   White to move                  Black to move
```

## Why four positions suffice

After either king move, **...Bxc1** is forced. The king on c2 can recapture, but **27.Kxc1 g2** loses. From c3 the king cannot reach c1. Both routes therefore require **27.Rxc1**.

After **26.Rf4**, the bishop must take that rook. Of thirteen legal moves after **26...Bxf4**, eleven lose to Black. The other two again move the king to c2 or c3, forcing **27...Bxc1**. Here too the king recapture from c2 loses to **28...g2**. This leaves four boards differing only in the king square and whether White retained the rook on h4.

| White king | White keeps the h4 rook | White gives up the h4 rook |
|---|---|---|
| c2 | 26.Kc2 Bxc1 27.Rxc1 | 26.Rf4 Bxf4 27.Kc2 Bxc1 28.Rxc1 |
| c3 | 26.Kc3 Bxc1 27.Rxc1 | 26.Rf4 Bxf4 27.Kc3 Bxc1 28.Rxc1 |

Any one verified White non-loss at these [four exact Black-to-move histories](rooks) would give White safety against 25...Bh6. Verified Black wins in all four would refute 25.Rh4. **All four remain open in this package.** The other White choices at move 25 and the earlier 22...Bh6 line have their own obligations.

## How the last refutation worked

**26.Kd1 Bxc1 27.Kxc1** reaches the same board as **26.Kc2 Bxc1 27.Kxc1**. Black wins with **27...g2**. Thirteen of nineteen legal replies yielded immediately to the first search. Six additional runs produced the remaining certificates. The last reply was **28.Kd1**. Its profile 14 search at scale 0 finished in 167,908,207 occupied slots. At scale 4 even a 236 million slot search with the same profile left two unresolved subtrees. The 27.Kxc1 subtree was inserted under both histories and replayed from each full prefix independently. The alternative **26.Kd1 Bxc1 27.Rxc1** also loses, this time to **27...Ng5**.

[Measurements](measurements.tsv) cover the finite searches with separate control rows for the last 28.Kd1 search. The selected runs expanded 648,791,506 nodes in 140.64 summed wall seconds on a shared GB10. The control rows used height 3, scale 4 and profiles 14 and 13 respectively. The rows count search outputs before assembly. Only the independently replayed trees count as results.

## Reproduce

Both archives contain finite proofs and use no external data. The [first](proofs.zst) covers the nineteen losing choices and 27.Kxc1 after 26.Kc2. The [second](rf4.zst) covers the eleven losing choices after the rook sacrifice and the later king recapture. The side to move is checked for every result. Full offline replay took 1.17 seconds. A four-worker rerun regenerated both archives in 48.00 seconds with byte-for-byte agreement on the uncompressed proof trees.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rh4
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/replay.sh" "$t/week" "$t/verified"
cat "$t/verified/rooks"
```

To regenerate both archives, compare the uncompressed proof bytes and repeat the same check, run the following. Omit `PARALLEL=1` for sequential search.

```bash
bash "$w/alternatives/d5/build.sh" "$t/week/jobs" "$t/tools"
PARALLEL=1 bash "$d/discover.sh" "$t/tools/split" "$t/search"
bash "$d/replay.sh" "$t/week" "$t/replayed"
```
