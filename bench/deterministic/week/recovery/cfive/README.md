# Two en passant transpositions after 1.c4 Nc6 2.c5

**White has verified wins against 14 of Black's 22 moves in this snapshot.** Four knight moves (Na5, Nb4, Nb8 and Ne5) and four pawn moves remain open. The [shallow search archive](shallow.gz) also includes 12 Black wins against specific White replies to knight moves. None of those wins settles the parent.

Two pairs of pawn moves reduce to five boards after Black recaptures. The initial two-square move makes en passant compulsory. Moving one square instead permits the same capture on an occupied square. Both legal histories reach the same full FEN.

| Black pawn move | Forced White move | Verified for White | Uncovered |
|---|---|---|---|
| 2...b5 or 2...b6 | 3.cxb6 | 3...axb6 4.b4 (266 nodes) | 3...cxb6 |
| 2...d5 or 2...d6 | 3.cxd6 | 3...cxd6 or 3...exd6 4.g4 (119 nodes each) | 3...Qxd6 |

The [six certificates](ep.gz) are paired across histories. The replay regenerates the legal captures, compares FENs and the actual continuation bytes, and checks every history with two independent rule implementations. It reports the four remaining recapture histories in `gaps`.

```sh
p=bench/deterministic/week/recovery/cfive
bash "$p/replay.sh" build/cluster-bin build/c5-replay
```

## Search measurements

The first [batch](batches/pioneers/) tested the five distinct recapture boards, four knight moves and their children on four occupied GB10 workers. Both engines received the same 201 positions and a 9.2 million slot budget per position. CPU used three processes per worker. CPU found 60 strategies and CUDA found 52, all covered by the CPU union. The slowest CPU worker took 23.755 seconds and the slowest GPU worker took 2.491 seconds. This compares two bounded searches with different coverage.

The two following GPU batches covered 449 of 1,521 and 2,560 of 13,271 target histories. They did not settle another second move. [Batch format and repetition instructions](../king6/#measurements) apply here too. These archives record search outcomes. Only the accompanying replayable trees are used for the claims above.
