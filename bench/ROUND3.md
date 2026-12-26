# Six opening searches, a last-queen theorem and five-man records

## Three checkable results

1. **[The central last queen](lastman/README.md).** On your turn with only a queen and no legal capture against a nonempty pawnless opponent, exactly d4, d5, e4 and e5 guarantee an immediate sacrifice against every placement. There is a short geometric proof. With enemy pawns, C++ and Rust agree on every exception. In particular, the guarantee still holds against any force containing a knight, king, queen or two rooks.
2. **[The unique rook sacrifice](fourpaths/puzzle/README.md).** A reachable position after 1.g3 c5 has 31 legal moves. Only 10.Rh6 wins. There are independent replays against every alternative. An optimal expanded strategy has 23 nodes. The setup and solution together admit two compulsory en passant captures.
3. **[Five-man tempo records](tempo-next/README.md).** Among 357,399,000,000 pawnless placements, the maximum shorter distance across opposite starting turns is 53 half-moves when whoever starts loses, and 94 when whoever starts wins. CUDA and CPU checks covered all 875 material classes. A fresh 100-ply draw clock eliminates eight of the 16 placements achieving the latter maximum. The report includes 11 replayed strategies and a clock-sensitive example.

## What changed in the openings?

We searched below all six first moves marked unresolved in the [survey](PRIOR-NEXT.md). **No previously unresolved first move was settled.** The table counts verified strategies in the three trial archives before deduplication. These are wins for the player identified at the individual starting position, not evaluations of the first move.

| First move | Successful trials |
|---|---:|
| 1.a4 | 246 |
| 1.b3 | 576 |
| 1.c4 | 926 |
| 1.g3 | 1,966 |
| 1.g4 | 100 |
| 1.Nh3 | 358 |

The [combined tally](qc/tally.sh) gives 4,172 replayed strategies, 4,151 distinct FENs and 4,119 different placements with side to move. Of these **4,068** had no matching solved root even by placement and turn in 16 earlier project result sets. Internal positions in other proofs and the public literature may overlap. Historical priority is unconfirmed.

The three opening studies used 10,031 trials on the remote GX10 and Sparks, with approximately 74.4 billion reported expansions. A trial can retry a previous position. The [c4 and Nh3 archive](openhunt/), [other four](fourpaths/) and [5.Qc2 follow-up](qc/) include measurements, proofs and commands. All research computation for this round ran remotely. Opening searches used native CPU workers. The five-man census also used CUDA. These workloads do not constitute a CPU versus GPU speed comparison.

## Next targets

Under 1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5, 5.Qc2 is the only remaining White reply in that line. After 5...Qxb5 the proposed Black plan has three explicit holes. A complete proof there would close a branch, leaving other White options earlier. Another test is the human usefulness of the [recapture heuristic](minimum/PLAY.md) and last-queen rule in actual games.
