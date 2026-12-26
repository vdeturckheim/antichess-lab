# A necessary sequence after 15...axb3

Start with the following antichess line.

```text
1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxa2 6.Rxa2 Bc5
7.Qxh7 Bxf2 8.Qxg7 Bxe1 9.Qxh8 Bxd2 10.Qxg8 Bxc1 11.Qxe8 Bxb2
12.Rxb2 a5 13.Qxe6 fxe6 14.e4 a4 15.Rb3 axb3
```

**Any winning White strategy here must begin 16.b6 cxb6 17.Ba6.** The proof has three steps.

1. White has 12 legal moves. Black has a checked win against each of the 11 alternatives to 16.b6.
2. Black must capture on b6 with the c-pawn. There is no other legal move.
3. White has 13 legal moves. Black wins against all 12 alternatives to 17.Ba6.

This reduces the White win question to proving a White win against all of **17...Rxa6, 17...Nxa6 and 17...Bxa6**. The exclusion certificates alone do not determine whether White wins, draws or loses.

From the repository root run `bash bench/c4root/bridge/replay.sh`. The script reconstructs the line from the initial board, enumerates every alternative, checks the three remaining captures and independently replays [23 compact Black strategies](exclusions.tar.gz). They represent 24,471 expanded nodes. The archive includes a CSV with move number, UCI move, result for the next player, expanded nodes, positions, winning decisions, maximum depth and longest quiet segment.
