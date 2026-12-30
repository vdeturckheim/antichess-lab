# White wins after 13...Kb5

White can force a win from [this exact 1.c4 history](manifest). The parent study already covered 20 other Black replies to 13.Bh3. This makes **21 out of 22**. Only **13...e5** remains outside this set. The opening is still open.

```text
1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 Nb4 5.Qxd7 Kxd7
6.Na3 Nxa2 7.Rxa2 e6 8.Ra1 Bxa3 9.bxa3 Qg5 10.g3 Qxd2
11.Kxd2 Kc6 12.Ra2 Kb6 13.Bh3 Kb5
```

White plays **14.cxb5**. The last missing line was **14...e5 15.Bxc8 Rxc8 16.b6 axb6 17.Nh3 Ne7 18.f4 exf4 19.gxf4**. That leaves Black 22 legal moves. The decisive step was to finish the three branches below, reuse the [17...Rf8 strategy](../follow/) and assemble upward. The final [move stream](1.zst) includes every legal Black continuation from 13...Kb5, including any earlier deviations.

| Branch | White's move | Distinct positions in its separate proof | Longest continuation in plies |
|---|---|---:|---:|
| 19...Rhg8 | 20.f5 | 596,833 | 150 |
| 19...g6 | 20.e3 | 2,691,291 | 180 |
| 19...h5 | 20.Ke3 | 924,478 | 146 |
| 17...Ne7 | 18.f4 | 3,042,667 | 184 |
| 13...Kb5 | 14.cxb5 | 3,283,269 | 192 |

The individual [measurements](stages.tsv) overlap. Combining the graphs allows a different winning choice on a shared board. The [final proof](sign.tsv) needs 2,065,558 recorded White moves. Its expanded size of 15,244,157,024,205,841,062,920 counts repeated visits in a tree. It is neither a search node count nor a lower bound.

## What worked

After 19...h5 we tried to solve an eight-piece ending at move 35. A six-piece cutoff proposed 21 exits, but the guide produced only 12 complete certificates. Reducing the cutoff to four pieces exhausted 119 million search slots with one profile. Instead we backed up five moves. From the [same earlier history](runs/pilot.log), the search found **30.Bd2 cxd2 31.Rxd2 c5 32.a5 c4 33.Rg3 hxg3 34.hxg3 c3 35.Ng1 cxd2**. Offering the other rook changed the ending. This route required one five-piece exit. The [endgame search](runs/endgame.tsv) generated a 96,051-state proof in 3.07 seconds excluding verification. The final check follows [four example lines](lines.uci) through the assembled strategy.

For 19...g6 we split at [eleven histories](g6.keys). The [reproduction package](../pilot/) regenerates the eleven witnesses. Shallow table probes guided the choice of cutoff and the [guide](../../../forcing/guide/) supplied actual moves. No table value is an axiom of this certificate. The two replays start with the original move history and check legality, mandatory replies, clock and repetition safety. A cutoff or missing strategy leaves a position unresolved.

## Check the results

Run on Linux from the checkout root with C++23, zstd, SQLite and Bash. A GPU and table files are unnecessary.

```sh
week=bench/deterministic/week
p="$week/recovery/strike/ten-g3/ne7"
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$p/replay.sh" "$t/bin" "$t/white" "$t/replay"
```

The script also rechecks the earlier sibling certificates and regenerates the list of legal replies. It verifies all returned JSON strategies for three [four-worker CUDA batches](runs/) with the [cluster tools](../../../../bridge/CLUSTER.md). At 38.4M, 22.8M and 12.4M slots, the batches returned respectively 2/30, 4/48 and 96/227 proofs. Of the 102 checked outcomes, 91 were Black wins. An adverse result can invalidate a White plan. Jobs came from different depths and include repeated work.

The CPU exploration logs contain two records per trial. The first gives full history, proof and disproof numbers, and reuse count. The next gives history, expansions, slots used, trees, gaps and elapsed seconds. These were White shared DFPN runs with profile 16 and scale 0.

| Log | Trials | Slot cap | Extraction depth | No remaining gap |
|---|---:|---:|---:|---:|
| [ca](runs/ca.log) | 28 | 53.5M | 6 | 10 |
| [cb](runs/cb.log) | 48 | 61.9M | 6 | 21 |
| [h5a](runs/h5a.log) | 6 | 140M | 10 | 3 |
| [h5b](runs/h5b.log) | 3 | 146M | 9 | 0 |

To rerun a trial, pass its history, `white`, the slot cap as an integer, `16 0`, depth and a new gap filename to `"$t/white/shared/split"`. Capture stdout for trees and stderr for diagnostics. The logs sample exploration under concurrent load. They omit other searches and do not measure a CPU versus CUDA speedup or predict the cost of 1.c4.
