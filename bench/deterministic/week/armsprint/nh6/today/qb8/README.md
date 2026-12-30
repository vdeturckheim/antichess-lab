# Only the g-pawn defense remains against 16.Nxd2

After [11.Ra3 Kc6 12.Re3](../finalreply/), the last unverified Black reply is **12...Qb8**. Continue through the [position after 14...Qxd2](base).

```text
1.c4 b5 2.cxb5 d6 3.a4 Nc6 4.bxc6 Nh6 5.g4 Nxg4 6.Qc2 Nxf2
7.Qxh7 Rxh7 8.Kxf2 Rxh2 9.Rxh2 Bd7 10.cxd7 Kxd7 11.Ra3 Kc6
12.Re3 Qb8 13.Rxe7 Qxb2 14.Rxf7 Qxd2

8  r . . . . b . .
7  p . p . . R p .
6  . . k p . . . .
5  . . . . . . . .
4  P . . . . . . .
3  . . . . . . . .
2  . . . q P K . R
1  . N B . . B N .
   a b c d e f g h
White to move
```

A capture is compulsory. Taking the queen loses with either piece. White's only remaining chance of winning is **15.Rxc7**.

| Decision | Verified results | Remaining moves |
|---|---|---|
| White on move 15 | Black wins after Nxd2, Bxd2, Rxg7 and Rxf8 | Rxc7 |
| Black after Rxc7 | White wins after Qxc1 and Qxe2 | Kxc7 |
| White after Kxc7 | Black wins after Bxd2 | Nxd2 |
| Black after Nxd2 | White wins against 16 of 17 replies | g5 |
| White after g5 | Black wins against 25 of 27 replies | [Rh4](../finalreply/rh4/) and [Rh6](../kb5/) |

Thus a White win on either rook sacrifice would complete the local 14...Qxd2 strategy once joined and replayed. Black would need both sacrifices covered to refute 15.Rxc7. This is a local condition. Other decisions remain higher in the opening.

## How we obtained the certificates

Two workers separately investigated the hard replies to 16.Nxd2. One proved **16...d5 17.Ba3 Bxa3 18.Rh6 gxh6**, using a four-piece exit, profile 13, scale 4, and 39.5 million slots after the two sacrifices. The [timings](d5.tsv) show 16.67 s for the proposal and 8.52 s for completion. Both verifiers replayed from the full history through 16...d5, including the compulsory captures. This [strategy](d5.sign) has 1,172,430 states and reaches 158 plies.

The other worker completed proofs for all fourteen other successes plus ...Rc8. On ...Rc8 the [first pass](early.tsv) exhausted six million steps. For five large continuations we used the [newly verified 17.Be6 strategy](../../../bh3/king/e4/) as a source of White moves and increased the budget to 48 million steps. The [result](white.tsv) on ...Rc8 has 2,913,654 states. Both budget and move hints changed, so the effect of each is unknown.

The [pilot runs](search.tsv) record batch, suffix from 14...Qxd2, proof and disproof numbers, expanded nodes, slots, reuses, probes, hits, elapsed and user seconds, peak KiB and exit code. The tests used four-piece exits, profile 13 and scale 4, except for the five-piece screen q5. The [completion measurements](measure.tsv) start with suffix, batch, guide steps, plan entries, states, decisions, internal microseconds and three groups of elapsed seconds, user seconds, peak KiB and exit code for construction and each replay. The [Black signatures](black.tsv) include the 25 eliminations after ...g5.

## Replay the 48 histories

The [offline replay](replay.time) took 17.34 seconds on a Linux GB10 including decoder compilation. It checks both independent rule implementations, reconstructs all five sets of legal replies and rejects any discrepancy or duplicate. No tables are required.

```bash
w=bench/deterministic/week
d=$w/armsprint/nh6/today/qb8
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
mkdir "$t/black"
ln -s "$t/week/verify-dag" "$t/black/verify"
ln -s "$t/week/verify-dag-bits" "$t/black/verifybits"
bash "$d/replay.sh" "$t/week" "$t/white" "$t/black" "$t/result"
```
