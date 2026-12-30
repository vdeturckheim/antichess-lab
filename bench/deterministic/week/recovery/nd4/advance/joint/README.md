# One strategy from 2.d4 through both difficult captures

The [next substitutions](fork/) and [16.Rxa6 proof](rook/) leave 56 pending histories and 25 full FENs. The proof also replays from 10.Kd2.

**Update.** [Three alternate decisions](switch/) reduced the 175 unresolved histories below to 65, representing 32 full FENs. [Resume the seven new targets on four ranks](flank/). The direct comparison below uses the original inputs.

**2.d4 is open.** We joined the [knight capture](../bxa6/) and [6...Nf5](../d4share/next/) plans, replayed the supporting witnesses, then compared CPU and CUDA on the outstanding positions. Neither direct pass proved a target. Splitting the search and combining CPU and GPU results proved one, covering two histories.

| Boundary after 1.c4 Nc6 2.d4 | Checked sibling trees | Open histories | Distinct boards | Distinct full FENs |
|---|---:|---:|---:|---:|
| Joined plan | 1,663 | 177 | 72 | 74 |
| After proving the 14.Bg2 position | 1,665 | 175 | 71 | 73 |

The count of boards includes the active player and en passant field. Full FENs also include clocks. Neither suffices to establish safe reuse. The checkers start from each opening history, including the different move orders. The table counts open leaves in a particular plan. Even one can hide an arbitrarily expensive search.

## The tactical result

Play **1.c4 Nc6 2.d4 Nxd4 3.Qxd4 g5 4.Bxg5 a6 5.Qxd7 Kxd7 6.Bxe7 Nxe7**. The other capture order is **5.Bxe7 Nxe7 6.Qxd7 Kxd7**. Both continue

**7.Nd2 Nd5 8.cxd5 Bxa3 9.bxa3 c5 10.dxc6 bxc6 11.g4 Rb8 12.Rb1 Rxb1 13.Nxb1 Qh4 14.Bg2**.

The capture on c6 is en passant. In this position Black wins with **14...Qxh2**. The two mandatory capture replies are **15.Rxh2**, answered by a 37-node CUDA certificate, and **15.Bxc6**, answered by a 503,112-node CPU certificate beginning **15...Qxh1**. Including the two parents gives 503,151 nodes. Both histories passed both checkers. The same 13...Qh4 plan still has an [unresolved 14.Nf3 reply](nf3/).

## Direct search and subsequent split

The [raw results](results.tsv) cover 74 representatives assigned round-robin to four shared GB10 machines. Each rank ran one CPU process and a resident GPU client concurrently. Each used a nominal cap of 48.6 million slots per target. The CPU used profile 16, scale 4, split depth 4. CUDA used material128. The two engines count work differently.

| Direct pass | Reported expansions | Slowest rank | Verified target outcomes |
|---|---:|---:|---:|
| CPU | 3,553,610,238 | 112.10 s | 0 |
| GPU | 414,380,206 | 27.78 s | 0 |

These are times to exhaust the chosen budgets. Neither engine recorded a finite time to proof on these direct runs. The CPU retained 1,350 checked subtrees and 3,421 deferred histories. The GPU screen then tried 799 immediate children and 7,500 grandchildren of the remaining moves. The two stages returned 277 and 2,693 checked outcomes, with seven more parent proofs and no target yet.

For each Black move with at least one known favorable answer and only one unclassified White reply, we tried the last reply on both engines. We found 30 such cases. The GPU used bands128 and 58 million slots. CPU ran afterward with 34.2 million slots, profile 14, scale 6 and depth 3. Two Black proposals failed, one was verified and the other 27 were inconclusive. No budget failure contributes a draw. The successful final CPU search took 1.69 seconds and reported 20,282,474 expansions. This excludes selection, earlier passes, composition and verification.

## Verify without CUDA

Run on Linux from the repository root with Bash, GNU awk, gzip, Zstandard and the [week build dependencies](../../../../).

```bash
week=bench/deterministic/week
p=$week/recovery/nd4/advance/joint
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$p/prepare.sh" "$t/bin" "$t/source"
bash "$p/measure.sh" "$t/bin" "$t/runs"
cmp "$p/results.tsv" "$t/runs/results.tsv"
bash "$p/finish.sh" "$t/bin" "$t/source" "$t/runs" "$t/after"
```

The [structural audit](audit.cpp) requires a legal Black decision and every legal White reply above the boundary. It validates the role of each finite or pending leaf. Two negative tests remove a required witness and duplicate a gap. The [measurement replay](measure.sh) regenerates legal child lists, verifies the saved trees and recomposes parents. Timings and no-result counters come from archived logs. The [assembler](finish.sh) reads additional TSV files after the four required arguments, accepting candidates only for keys listed in [requests](requests). It reports an opening verdict only after two successful replays from 2.d4. A White win at an interior leaf could refute a particular Black strategy and would still leave alternatives open.

## Repeat the searches

On each worker set `rank` to 0, 1, 2 or 3 and `owner` to the existing [CUDA service](../../../../gpu/). Use a fresh output location for each invocation.

```bash
bash "$week/alternatives/sweep/build.sh" "$t/fold"
bash "$p/race.sh" "$t/bin" "$owner" "$t/native" "$rank" cpu &
pid=$!
bash "$p/race.sh" "$t/bin" "$owner" "$t/device" "$rank" gpu
wait "$pid"
bash "$p/branches.sh" "$t/bin" "$owner" "$t/branches" "$rank" "$t/fold" search
bash "$p/last.sh" "$t/bin" "$owner" "$t/branches" "$rank" "$t/last" search
```

The [archiver](save.sh) records the zero-direct-win experiment and requires those conditions. New results should be checked on their own merits. To continue from the published evidence, use the verified `runs` directory from the replay, a fresh lane per rank and a Unix deadline in `end`. The book keeps checked partial results and the initial Black proposals come from the CPU splits.

```bash
bash "$p/seed.sh" "$t/bin" "$t/runs/$rank" "$t/lane" "$rank"
ROTATE_EPOCH=joint1 SHARED_BOOK=1 TRACK_FILE="$t/lane/tracks" \
  SLICE_SECONDS=23 STEPS=9 MIN_FREE_KB=178000000 MIN_RAM_KB=48500000 \
  bash "$week/alternatives/supervise.sh" "$t/bin" "$owner" "$t/lane" "$rank" "$end"
```
