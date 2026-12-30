# Queen sacrifice after 5.Kxe2

From **1.c4 b5 2.cxb5 d6 3.g4 Bxg4 4.Qc2 Bxe2 5.Kxe2 Nd7**, try **6.Qxc7 Qxc7 7.a4 Qxc1 8.b6**. Both Black queen captures are forced. We found independently checked White wins for **five of six** legal replies to 8.b6. The largest is **8...axb6**, with 230,951 distinct states, 110,219 White choices and 1,796,428,621 visits if expanded as a tree. This is a conditional result. Neither 5...Nd7 nor the opening has been decided here.

| Position after the chosen White move | White wins against Black replies | Remaining replies in this package |
|---|---:|---|
| 8.b6 | 5/6 | 8...Qxb2 |
| 8...Qxb2 9.bxa7 | 3/4 | 9...Rxa7 |
| 9...Rxa7 10.Ra2 | 3/4 | 10...Rxa4 |
| 10...Rxa4 11.Rxa4 | 1/2 | 11...Qxd2 |
| 11...Qxd2 12.Kxd2 | 11/17 | ...Nb8, ...e5, ...e6, ...Kd8, ...g5, ...g6 |

The rows are nested. The [six complete histories](open) describe the remaining frontier for this fixed policy. A loss for one of these choices would leave other White moves to try.

The [next probes](follow.tsv) cover 18 of 19 Black replies to **12...e6 13.Nc3** (only ...e5 missing) and 18 of 19 after **12...e6 13.Nf3** (only ...g5 missing). Each White choice needs its own complete set of replies. Against **12...Nb8 13.Nf3**, 12 of 16 replies are covered. The [second list](follow-open) records these six deeper gaps separately.

## Two ways to reuse a queen capture

On **8...axb6 9.Nf3**, consider **9...Rxa4 10.Rxa4**. Winning continuations after **10...Qxf1 11.Rxf1** and **10...Qxd2 11.Nfxd2** can be replayed when Black takes with the queen first and exchanges the rooks afterwards. The two transpositions close 9...Qxf1 and 9...Qxd2 along with the original 9...Rxa4. The verifier follows both orders from the initial position.

For **9...Qxb2 10.h4**, two capture orders meet again. One is **10...Qxd2 11.Nbxd2 Rxa4 12.Rxa4**. The other is **10...Rxa4 11.Rxa4 Qxd2 12.Nbxd2**. The hard continuation is **12...g5 13.hxg5 h6 14.Rxh6 Rxh6 15.gxh6 Bxh6 16.Ra5 Bxd2 17.Kxd2 bxa5 18.Ne5 dxe5 19.f4 exf4**. The seed strategy there covers 162,923 states. The assembled strategy after 8...axb6 passes both DAG checkers, including every Black reply and all promotion choices encountered.

We also tested 88.5 million slots per position on the seven replies still open after an initial pass at 12.Kxd2. In [direct](direct), profile 14 at scale 4 consumed 616,293,831 expansions in 130.30 summed search seconds with no root certificate. Columns match the [comparison](../../../../../). Decomposing **12...f6 13.Nf3** instead, then retrying just three replies with 41.2 million slots each, yielded a checked 200,889-node win against 12...f6. These are observations from exploratory searches on shared hardware. They do not compare processor speeds.

## A separate check on 5...a6

After **5...a6 6.bxa6 Rxa6 7.Qxc7 Qxc7 8.b4 Rxa2 9.Rxa2 Qxc1 10.Nf3 Qxf1 11.Rxf1 Na6 12.Rxa6 Kd7 13.Rxd6 Kxd6 14.Ne5 Kxe5 15.d4 Kxd4 16.Nc3 Kxc3 17.Rb1 Kxb4 18.Rxb4**, the [White strategies](a6/wins.tsv) cover eight of ten replies. Under 18...h6 19.Rd4 they cover eight of nine. Both remaining plans encounter ...f5. A [Black strategy](a6/counter.tsv) rules out **18...f5 19.Rg4 fxg4 20.Kf3 gxf3** for White. It does not settle other continuations.

## Reproduce on Linux

Run from the repository root with the [week dependencies](../../../../../../build.sh), Bash, tar and zstd.

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/remaining/queen/king
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/audit"
bash "$d/regenerate.sh" "$t/bin" "$t/search"
```

Replay reconstructs the 8...axb6 certificate in `audit/merged`, checks both [DAG results](results.tsv), verifies the [tree inputs](stem.tsv) and [other replies](replies.tsv), enumerates the outstanding histories and replays the separate 5...a6 controls. No CUDA or table files are needed.

The optional second script repeats 151 selected CPU searches plus [47 for the deeper probes](follow.search) and compares the composed trees byte for byte. The [input rows](search) give full prefix, slots, profile, scale, final proof and disproof numbers, expansions, slots used and search seconds. The selected runs omit exploratory failures. The stored DAG witnesses remain fixed inputs. They used a five-piece table-guided pilot, followed by full play to terminal positions. For example, the 19...exf4 pilot used 18.1 million slots, profile 16, scale 4 and prune 6. Only independent replay determines an outcome.
