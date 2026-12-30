# The b-pawn after 8...c5

After **1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5**, Black has a verified win against
**15 of the 21** legal ninth moves. The [six remaining moves](others.keys)
are **9.Na3, Kc3, Kd1, Kd3, Ke1 and Ne2**. The evaluations of 8...c5
and 2.b4 remain open.

Black answered thirteen of the alternatives with short proofs found
in a GPU screen. Deeper CPU search eliminated two more. Both **9.Kc1**
and **9.Ke2** lose to **9...b5 10.cxb5 Ba6 11.bxa6 c4**. The first line
continues 12.Bxc4 Qa8 13.Bxf7 Qxg2. Its full strategy has 127,827
distinct states and a longest branch of 172 plies.

**Follow-up.** [9...Qc7](qc7/) refutes 9.Kd1, 9.Kd3 and 9.Ke1. [9...e5 beats 9.Na3](../../../gpu/narrow/) and [9...Qc7 beats 9.Ne2](../../../gpu/narrow/exchange/be6/). Only 9.Kc3 remains after 8...c5. The counts below describe the first study.

## A tempting pawn push loses

For **9.Kc3 b5** the compulsory capture **10.cxb5** leaves Black 18
moves. Four remain open in this study. The [coverage records](coverage)
count only replies with fully checked White wins. They describe the
specified plans. The counts overlap and cannot be added.

| After | White wins | Other replies |
|---|---:|---|
| 10.cxb5 | 14/18 | c4, Ba6, Qa5, Qc7 |
| 10...c4 11.Bxc4 | 15/17 | Ba6, Qc7 |
| 10...Ba6 11.bxa6 | 8/19 | See the ba row |
| 10...Qa5 11.Kb4 | 2/3 | Qxb5 |
| 10...Qc7 11.Kb4 Qxh2 12.Rxh2 cxb4 13.Rxh7 Rxh7 14.b6 | 19/21 | Ba6, Rh3 |
| 10...Qc7 11.Kb4 cxb4 12.b6 Qxh2 13.Rxh2 | 15/16 | Ba6 |

The strongest caution about these counts comes after **10...c4 11.Bxc4
Qc7 12.Bxf7 Kxf7 13.b6**. Every row below has exactly one winning reply for
Black. Every other legal Black move loses.

| Position | White wins | Black wins |
|---|---:|---|
| After 13.b6 | 2/3 | 13...Qxc3 |
| After 13...Qxc3 14.Nxc3 | 15/16 | 14...d5 |
| After 14...d5 15.Nxd5 | 18/19 | 15...Bh3 |

Both knight recaptures are compulsory. At the last position White must
choose among Nxh3, gxh3 and Nxe7. The Black strategy covers all three.
The [Black replay](black.sign) from 13.b6 has 24,396 states and a
longest branch of 54 plies. A different move, **13.Nd2**, still has a
chance. After 13...Qxh2 14.Rxh2, only 14...Ba6 remains without a White
proof among 16 replies.

## Reusable targets

The [equalities](equalities) pair complete UCI histories that reach the
same FEN. Two pairs help select work after 10...Qc7 11.Kb4. The two arms
in the table can meet after 15.Bxa6. On the first play 14...Ba6 15.Bxa6.
On the second play 13...Ba6 14.Rxh7 Rxh7 15.Bxa6. The off-line capture
14...Bxf1 loses to White. In the first arm, playing ...Rh3 and ...Ba6 in
either order, with gxh3 and Bxa6 in answer, also gives a shared board.

After 8...b5 9.cxb5, Black still has a pawn on c7 that blocks both
...Qc7 and ...Qa5. The moves 9...c6 and 9...c5 force 10.bxc6, an en
passant capture in the second case. Both reach the same position. The
line 9...Ba6 10.bxa6 c5 11.Kc3 reaches the board from 8...c5 9.Kc3 b5
10.cxb5 Ba6 11.bxa6 with a different quiet clock. Board agreement is
useful for discovery. Each proof needs fresh full-history replay.

## Offline reproduction

From the checkout root on Linux, build the independent array and bitboard
verifiers for both sides. The replay uses no GPU or table data.

```bash
week=bench/deterministic/week
d=$week/alternatives/bc6/pawn
tmp=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$tmp/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$tmp/bin" "$tmp/white"
bash "$d/replay.sh" "$tmp/bin" "$tmp/white" "$tmp/replay"
```

The replay checks every archived tree twice, validates the result for the
correct side, enumerates every legal reply at the [listed histories](groups)
and reconstructs the strategies from the prefix. It compares both checkers'
[White](white.sign) and [Black](black.sign) records, including the history,
result for the side to move, unfolded size, distinct states, decisions and
maximum length in plies. Only completed wins are counted.

## Measurements

The headerless files record selected trials on a shared Linux GB10 system.
Do not interpret these numbers as a CPU versus GPU speedup. The jobs
asked different questions.

- [CPU splits](cpu.tsv) list batch, number, history, target, slots, profile,
  scale, split depth, proof and disproof numbers, reuse, expansions, used
  slots, retained fragments, gaps, internal seconds, wall seconds, peak
  KiB and exit code. The [shared search](../../d5/) ran without WDL.
- [GPU scouts](scout.tsv) list batch, round, budget, positions, histories,
  expansions, verified, desired, rejected, requests, GPU service milliseconds,
  request microseconds and wall microseconds. The alternative screen covered
  the 20 other White moves and their 340 Black replies. Partial scout
  results do not exempt any reply from verification.
- The [pilot record](pilot.tsv) starts with a history after 20.f3 in the
  9.Kc1 proof. The [Black pilot](../../../recovery/strike/ten-g3/pilot/)
  used 11.3 million slots, profile 14, scale 4, four-piece exits and
  pruning through six pieces. Its counters and timing precede the guide
  counters, guide timing and both verifier timings. Each timing row is
  wall seconds, peak KiB and exit status. No table outcomes are assumed
  by the final certificate.
