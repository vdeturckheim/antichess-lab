# What can Black reuse after 6.Rxa2?

[16...Kg7 cannot force a win](c5/) in the 15.c5 line after the queen recapture. After 16...Ra3 17.Nxa3, White can [avoid defeat against 17...c6](c5/c6/), leaving [17...Nc8](c5/nc8/) as the only unresolved option for Black there.

**The four eighth moves studied here are open.** After either 6...Bxd7 or
6...Qxd7, Black can beat **15.e5** in the 8.h3 line below. Both CPU checks
accept the 17,104-node strategy on both histories. Six remaining boards
cover thirteen unresolved histories in the proposed attacks on 8.d3 and
8.h3. The [2.Qc2 status](../FINISH.md) is unchanged.

Start in antichess with compulsory captures.

```text
1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 Nb4 5.Qxd7 Nxa2 6.Rxa2
```

## Testing the earlier capture order

The shorter experiment was to import moves from the [knight archive](../knight6/).
These two legal paths reach the same FEN after 5.Qxd7.

* 5...Kxd7 6.Nc3 Nxa2 7.Rxa2 e6 8.Rxa7 Rxa7
* 5...Nxa2 6.Rxa2 Kxd7 7.Rxa7 Rxa7 8.Nc3 e6

The archived 7.Rxa2 witness instead starts with 7...Ba6 and gives White
8.Rxa6. Generating **all 870 Black reply histories** after the 54 White
eighth moves across the three recaptures and joining internal proof moves
found no new eighth-move result. In [baseline.sh](baseline.sh) the snapshot,
the snapshot with these extra edges and the expanded donor pool each
verified **7/18** after 6...Bxd7, **3/18** after 6...Qxd7 and **5/18** after
6...Kxd7. In all three tests 7.Rxa7 Rxa7 follows the recapture.

## Two attacks with shared work

The second experiment uses [shared DFPN](../../alternatives/d5/). Follow
either **6...Qxd7 7.Rxa7 Rxa7** or **6...Bxd7 7.Rxa7 Rxa7**.

### 8.d3

| Recapture | Continuation |
|---|---|
| 6...Qxd7 | 8.d3 Qxd3 9.exd3 g5 10.Bxg5 Bf5 11.Bxe7 Bxd3 12.Bxf8 Kxf8 13.Bxd3 |
| 6...Bxd7 | 8.d3 g5 9.Bxg5 Bf5 10.Bxe7 Qxd3 11.exd3 Bxd3 12.Bxf8 Kxf8 13.Bxd3 |
| 6...Bxd7 | 8.d3 g5 9.Bxg5 Bf5 10.Bxe7 Qxd3 11.Bxf8 Kxf8 12.exd3 Bxd3 13.Bxd3 |

All three paths reach the same board. Try **13...Ne7 14.Bxh7 Rxh7**.
Black has replayed wins against **18 of 19** moves. Only **15.c5**
remains. A Black win there, replayed on all three histories, would cover
8.d3 under both recaptures. White has checked wins against six of the
19 legal Black moves at move 13, and ten of the 19 Black moves
after 15.c5 Rxh2 16.Rxh2. The [counterexamples](white.tsv.gz) are kept
separate from the Black strategy.

### 8.h3

* With the queen on d7, play 8.h3 Qxd2 9.Nxd2 Bxh3 10.Rxh3 Kd7 11.Rxh7 Rxh7.
* With the bishop on d7, play 8.h3 Bxh3 9.Rxh3 Qxd2 10.Nxd2 Kd7 11.Rxh7 Rxh7.

Again the boards coincide. Black covers 13 of 16 White responses outright.

| White move | Candidate continuation | Still needed |
|---|---|---|
| 12.b4 | Ra5 13.bxa5 c5 14.Nb1 g5 15.Bxg5 Kc6 | 16.Bxe7 |
| 12.c5 | No selected reply | 12.c5 |
| 12.e4 | Ra4 13.b3 Rxc4 14.bxc4 c5 15.Ke2 Kc6 | 16.Kd3 |
| 12.e4 | Same line through 14...c5, then 15.Ne2 Kc6 | 16.Nc3 and 16.Nd4 |

After 14...c5, **15.e5 loses to 15...Kc6**. The
last missing witness came from a separate search after 16.e6 Rh3 17.gxh3
Nh6 18.Bb2 Kb6 19.Bxg7. The check includes every legal White alternative.

## Reproduce on Linux

Use Bash, GNU utilities, zstd and the [week build](../../). Each command
writes into a fresh directory. No worker book or GPU is needed.

```bash
week=bench/deterministic/week
p=$week/recovery/commute
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$p/baseline.sh" "$t/bin" "$t/baseline"
bash "$p/replay.sh" "$t/bin" "$t/checked"
bash "$week/alternatives/d5/build.sh" "$t/bin/jobs" "$t/shared"
bash "$p/regenerate.sh" "$t/bin" "$t/shared/split" "$t/rebuilt"
```

The [120 Black strategies](black.tsv.gz) expand to 249 full histories
with 193,253 replay nodes. The 16 White witnesses expand to 48 histories
with 11,019 nodes. Totals count overlapping trees. [Replay](replay.sh)
enumerates all legal siblings on the partial Black plans, compares the
full FENs at the shared gaps, and runs the array and bitboard checkers
on every transported tree. [Regeneration](regenerate.sh) repeats the
searches used for the two archives and compares the uncompressed bytes.

[Trials](trials.tsv) records 298 calls in sixteen waves on one GB10 host,
using up to two concurrent CPU searches. The counters sum to 2,500,757,575
expansions and 485.47 search seconds including repeated work, excluding
independent replay and regeneration. Each row gives the history, objective,
budget, profile, scale and extraction depth for `split`, root proof and
disproof numbers, shared hits, expansions, slots used, exported rows,
pending leaves and elapsed seconds. These are search measurements under
concurrent load. A pending leaf has no adjudicated value.

For future work, supply verified Black wins at any subset of the six
[representative histories](open.keys) in the optional extra file
below. One row is a history, a tab and a JSON tree.

```bash
bash "$p/replay.sh" "$t/bin" "$t/updated" extra.tsv
```

The output directory includes the missing representatives in `remaining`,
the exact history list in `plans` and any independently checked eighth-move
closures in `closed.tsv`. Other eighth moves remain separate obligations.

## Four-worker assignment

[assign.sh](assign.sh) verifies the input trees on each worker, checks all seven FENs and prepares a restartable local book. Rank 0 takes 15.c5, which has three incoming histories. Ranks 1 and 2 divide the five other shared boards. Rank 3 searches [21.Bxd2](../strike/ten-g3/e5/ka5/). It starts with 13 checked White counters to Black replies and 21 others from the preceding decision. The later 21...Nh8 stream remains a separate DAG certificate.

Run each on a separate Linux GB10 with the [resident GPU service and recovery tools](../). Supply the local GPU owner directory, rank from 0 to 3 and a Unix deadline. The deployed test uses a 33-second CPU slice, 50,000,000 KiB available-memory gate, a 184,000,000 KiB disk gate raised to 192,000,000 KiB on rank 1 and a common campaign deadline. The scheduler rechecks available space before starting attempts. A gate cannot guarantee constant free memory during a search.

```bash
p=bench/deterministic/week/recovery/commute
bash "$p/assign.sh" "$bin" "$jobs" "$rank"
floor=184000000
if [[ $rank == 1 ]];then floor=192000000;fi
SLICE_SECONDS=33 MIN_RAM_KB=50000000 MIN_FREE_KB=$floor \
  bash "$p/../campaign.sh" "$bin" "$owner" "$jobs" "$rank" "$deadline"
```

An accepted win at one of the six representatives still has to pass the transport and assembly test above. A completed attempt with pending leaves has no assigned outcome.

All seven [first attempts](assignments/) finished without a root verdict. Rows contain the Unix completion time, attempt number, history, side sought, CPU steps, root sign, proof size, pending histories, proposal graph size, final book hits and final inserts. Zero in the sign field means unknown. Each rank keeps separate graph checkpoints and the four machines run concurrently.
