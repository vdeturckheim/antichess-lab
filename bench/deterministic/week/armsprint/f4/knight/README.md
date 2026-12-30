# One position after two exchanges on d5 and f7

Consider the alternative **10...Nf6** in the [6.b4 line](../). After 10.Qxa5 Nf6 11.Qxc7 d5, Black wins against 12.Qxc8. The two other choices allow these continuations.

1. 12.Bxd5 Nxd5 13.Qxf7 Kxf7
2. 12.Qxf7 Kxf7 13.Bxd5 Nxd5

Black also beats the deviation 13.Qxc8 in the first line. Both orders reach the board below.

```text
8  . . b . . b . r
7  . . . . . k . p
6  . . P . p . . .
5  . . . n . . . .
4  . . . . . . . .
3  . . . . . . . .
2  P . . P P . . P
1  R N B . K . N R
   a b c d e f g h
White to move
```

Black wins against **17 of 18** White moves. The remaining move **14.c7** forces 14...Nxc7. Here Black beats **9 of 17** White moves. The eight open choices are Ba3, Kf1, Kf2, Nh3, e3, e4, h3 and h4. Both histories passed both independent checks, with the same totals of 22,407 and 4,057 states across the respective sets of certificates.

## The cost of the last move

The next search gathered 70 unresolved histories at move 17. Three pairs had the same board. A CUDA batch evaluated 67 positions, expanded 55,993,225 nodes and returned 15 verified Black wins in 3.074 seconds wall time. [The timing](rounds.tsv) includes two service requests, and the [per-history rows](trace.tsv) include the duplicated histories. The 15 wins completed **zero** additional move-15 roots. Joining from move 10 still leaves [51 distinct missing positions](open). Another Black choice could avoid some or all of them.

[Search logs](search.csv) cover 40 CPU searches including unsuccessful follow-ups. They total 1,329,063,789 expansions and 316.258 summed search seconds. The fields match the [parent study](../). The initial [move-14 GPU rows](move14.tsv) belong to a [larger batch](move14-batch.tsv). Its timing includes unrelated positions. The archive fixes the strategy after adding the 15 CUDA wins.

## Replay

Run the [parent build](../) and then use the following command from the repository root.

```bash
bash "$d/knight/replay.sh" "$t/week" "$t/knight"
```

This checks 274 component trees, compares both positions, reconstructs the missing frontier from move 10, regenerates both sets of legal moves and verifies each solved root separately in both move orders. Replay took [1.07 seconds](replay.time) on the Linux worker.
