# Testing 16.Ra3 in the 1.c4 campaign

**24 of 26 Black replies have terminal White strategies.** The two remaining defenses are **16...Ba1** and **16...Bc3**. Neither is assigned a result. The count is local to this position and gives no estimate of work left on 1.c4.

The [shared rook study](shared/) checks 34 positions common to the two remaining defenses. It proves five local outcomes across four histories each.

## Reach the position

1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxd2 6.Kxd2 Ne7 7.Qxc7 Nbd7 8.Qxa7 Rxa7 9.b4 Rxa2 10.Rxa2 Ba6 11.bxa6 Kd8 12.Kd1 Nc5 13.bxc5 g5 14.Bxg5 Bg7 15.Bxe7 Kxe7 16.Ra3

```text
7r/4kpbp/P3p3/2P5/8/R7/4PPPP/3K1BNR b - - 1 16
```

The other route, 12...g5 13.Bxg5 Nc5 14.bxc5 Bg7, reaches the same state. Black has alternatives before the two routes meet. In particular this experiment does not address 13...Bg7 or 13...Nf6 after 12...g5 13.Bxg5.

## What changed

An initial set of 23 strategies left three gaps. For **16...Kd6**, White has to play **17.cxd6**. Splitting the search there allowed independent attempts against all 20 replies. We divided the harder branches again, tested several White moves against their entire reply sets and assembled the winning strategies. Only independently replayed wins counted. The resulting [16...Kd6 stream](streams/e7d6.dag) uses 15,408 White decisions across 31,559 distinct states. It unfolds to 158,422 nodes. The longest line is 62 half-moves from the position after Kd6.

The useful shortcut was to change the order of two captures. Each row reaches the same board in both columns, with the same side to move, no en passant right and a zero quiet clock.

| King first | Bishop first | Verified White win after the second move pair |
|---|---|---|
| 16...Kd6 17.cxd6 Bc3 18.Rxc3 | 16...Bc3 17.Rxc3 Kd6 18.cxd6 | [Rook on c3](streams/g7c3a3c3e7d6.dag) |
| 16...Kd6 17.cxd6 Ba1 18.Rxa1 | 16...Ba1 17.Rxa1 Kd6 18.cxd6 | [Rook on a1](streams/g7a1a3a1e7d6.dag) |

In the bishop-first lines Black still chooses the seventeenth move. The two extra streams establish wins against **17...Kd6 only** in those lines and are excluded from the 24. A next step is to find continuations that work against the other king, rook and pawn moves. A refutation of Ra3 would still leave other White moves to examine.

## Replay

On Linux with Bash and C++23, from the repository root run

```sh
bash proving-c4/kd8/ra3/verify.sh
```

The [verifier](verify.cpp) replays legal moves from the initial board, checks the transpositions and enumerates the 26 Black replies. Each filename encodes UCI moves from the position after Ra3. The [independent array checker](../../../bench/hard-search/check-dag.cpp) specialized for White reconstructs the strategy from a stream of White choices, enumerating all Black replies. It rejects cycles, illegal moves, clock violations and unused moves. No table files, engine evaluations or search caches are required. The last move before Ra3 is a capture, and the approach itself contains no repeated position.

The [results](results.csv) sum to 187,410 unfolded nodes and 55,170 states counted separately across the 24 immediate replies. The maximum quiet run was 20 half-moves. Overlap across files makes the state sum unsuitable as a count of globally unique positions. These figures describe certificates, not search effort or historical priority.
