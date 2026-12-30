# Filtering refuted plans after 5...Kxd7 6.Nc3

**2.Qc2 remains unresolved.** In the [king capture plan](../FINISH.md), 6.Na3 and 6.Nc3 are the two unanswered replies out of 19. Our test starts at

```
1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 Nb4 5.Qxd7 Kxd7
6.Nc3 Nxa2 7.Nxa2
```

**Update.** [9.Nh3 and 9.h4 both lose](ninth/) after 7...e6 8.c5 Bxc5. Together with the earlier evidence this gives 14/18. The table below shows the starting snapshot used by the original replay.

After this knight capture, the king and pawn can each move to e6. The two strategies require different certificates.

| Strategy | Verified Black wins | White choices left |
|---|---:|---|
| 7...Ke6 | 17/19 | 8.c5 and 8.g4 |
| 7...e6 | 17/19 | 8.Nb4 and 8.c5 |
| 7...e6 8.c5 Bxc5 | 12/18 | 9.b3, d4, Kd1, e3, Nh3 and h4 |

Completing either of the first two rows would suffice here. The [other capture 7.Rxa2](../knight6/) already loses to Black. We must assemble 6.Nc3 and settle 6.Na3 to complete the plan. The two checkers accepted the [supporting trees](support.gz) and the [9.f3 strategy](f3.gz). That strategy uses 31,763 recorded decisions covering 68,535 distinct states, 81,281 unfolded visits and at most 46 plies.

## Why an apparently shorter plan was impossible

After **7...Ke6**, either **8.c5** or **8.g4** forces **8...Qxd2**. Black beats 9.Bxd2 in both positions. Following **9.Kxd2**, the old selector favored **9...Rb8** in both lines. It was minimizing the number of missing continuations, so even a known refutation could appear to cost just one more job. In both cases **10.b3 wins for White** in a 25-node tree.

The [assembler](../../bridge/join.cpp) now accepts `JOIN_COUNTER=1` alongside `JOIN_SELECT=1`. It verifies each supplied counterexample, excludes the corresponding board when ranking plans and propagates the exclusion through the candidate graph. An exhausted choice returns to the scheduler. A board match supplies no proof. A successful assembly still has to replay over all legal defenses at the full history with both checkers.

The [controlled comparison](counter.gz) has 88 trees. The original selector returned nine gaps under the refuted rook moves. The new selector returned 15 under 9...g5. Testing these gaps produced a [17,724-node loss](f4.gz) for Black after **8.g4 Qxd2 9.Kxd2 g5 10.f4**. Rebuilding one level up proves White wins after that 9...g5 in 17,725 visits. Rerunning the selector [reopens the 8.g4 branch](final) and leaves nine other histories below 8.c5. No result for the other 9...g5 follows.

## Replay on Linux

Use a fresh output directory and the [week build](../../README.md). The script compares both policies and verifies the signed outcomes and missing sets. The last test passes an already solved DAG through the new selector and independently rechecks the resulting stream.

```sh
p=bench/deterministic/week/recovery/king6
w=$PWD/build/cluster-bin
bash "$p/replay.sh" "$w" build/king6-replay
```

## Distributed search

The [twelve targets](assign) cover the six remaining replies to 8...Bxc5, four captures after 8.Nb4 Bxb4 9.Rxa7 Bxd2, and the two gaps after 7...Ke6. These are jobs under proposed plans. They are neither mutually necessary nor guaranteed winnable. Each rank receives three distinct histories. Initializing all four ranks independently rechecks 10,853 history-specific strategies totaling 2,907,224 visits, including overlapping subtrees. Scheduling uses the saved graph. Only a full replay can close a target.

Set rank, owner, end time and leaf configuration as in the [resident worker instructions](../). Preserve each directory when resuming.

```sh
out=$PWD/build/king6-worker
bash "$p/prepare.sh" "$w" "$out" "$rank"
MIN_RAM_KB=45000000 SLICE_SECONDS=48 \
    bash "$p/../campaign.sh" "$w" "$owner" "$out" "$rank" "$end"
```

## Measurements

[Cluster batches](batches/) record exact target histories, mover signs and node counts for returned trees, per-worker metrics, configurations and coverage. Measurements omit transport and final assembly. Results are sensitive to reuse, concurrent clients and budget. The trials began before the counterexample filter. The routeaware trial enabled it during final assembly. None proves a time to solution for 1.c4.

To repeat a batch with the [cluster driver](../../bridge/CLUSTER.md), choose a new run name. The metrics columns are worker rank, uncached targets, CPU proofs, CPU milliseconds, CUDA proofs, CUDA milliseconds and local elapsed milliseconds.

```sh
r=$p/batches/routeaware
read -r name side mode slots root coordinator workers threads <"$r/config"
gzip -dc "$r/keys.gz" >jobs
./proof --run "repeat-$name" --engine "$mode" --slots "$slots" \
    --threads "$threads" --targets jobs "$side" "$root"
```

The CPU logs below use the [shared DFPN binary](../../alternatives/d5/build.sh). Each pair of rows gives history, proof and disproof numbers, shared hits, then history, expansions, slots used, extracted subproofs, unresolved leaves and search seconds. The runs were interleaved with GPU batches. Use the odd rows as input histories. A search bound has no value as evidence of an outcome.

| Log | Side | Slots | Profile | Scale | Extraction depth |
|---|---|---:|---:|---:|---:|
| [spire](spire.log) | Black | 71,600,000 | 13 | 10 | 7 |
| [pawn9](pawn9.log) | Black | 44,800,000 | 13 | 10 | 5 |
| [nearest](nearest.log) | Black | 28,500,000 | 14 | 5 | 6 |
| [rookavoid](rookavoid.log) | Black | 55,000,000 | 13 | 10 | 6 |
| [opp](opp.log) | White | 9,300,000 | 13 | 10 | 5 |
| [foc](foc.log) | Black | 63,800,000 | 13 | 10 | 7 |
| [deep19](deep19.log) | Black | 38,500,000 | 13 | 10 | 6 |

For example, regenerate the 10.f4 refutation on a fresh build.

```sh
bash "$p/../../alternatives/d5/build.sh" "$w/jobs" build/shared-king6
k=$(tail -2 "$p/opp.log" |head -1|cut -f1)
build/shared-king6/split "$k" white 9300000 13 10 5 gaps >candidate
gzip -dc "$p/f4.gz" |cmp - candidate
```
