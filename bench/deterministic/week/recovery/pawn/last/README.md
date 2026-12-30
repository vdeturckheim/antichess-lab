# 7...Qxg2 is Black's remaining chance in this line

After **1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 d6 5.Qxc6 d5 6.cxd5 Qxd5 7.Qxe8** Black has three compulsory captures. White wins against [7...Qxa2](../qxa2/) and [7...Qxd2](../kd2/). The third, **7...Qxg2**, remains open. If White wins there, 5...d5 fails as a Black winning strategy against 5.Qxc6. A Black win there would still leave 7.Qxc7 to prove. Other Black choices at earlier moves remain available.

The [assembler](assemble.sh) replays the full history, verifies both White certificates with two CPU checkers, and regenerates all Black choices. On the initial files it visits 546,278 distinct states before reporting a single gap. An open assembly emits no certificate. To extend it, append pairs of manifest and directory arguments with verified White strategies under the gap. Only a complete root passing both checks earns `WHITE_WIN`.

## After 7...Qxg2

Black already beats 8.Qxe7. White needs one win among **8.Qxc8, 8.Qxf8 and 8.Bxg2** to refute this line. The following trials used the four occupied GB10 machines and full histories. The target counts include repeated calls and book hits.

| Run | Scope | Targets | Reused | Verified union |
|---|---|---:|---:|---:|
| finalwave | All three choices, quiet depth one, ply limit eight | 33,615 | 0 | 19,936 |
| finaltwo | Previously open continuations and intermediate positions | 11,360 | 0 | 2,701 |
| xcw | Five remaining Black replies to 8.Qxc8 and their immediate continuations | 21 | 5 | 5 |

The two GPU passes used 940,000 and 3,900,000 slots. The retry used CPU and CUDA concurrently at 80 million slots and two CPU processes per worker. It resolved none of the 16 uncached targets. The [job archives](trials/) contain exact histories and the per-rank measurements in the [same format as the previous trial](../other/). We retain 10,399 checked rows under 8.Qxc8, including the 27-node win against 8...Qxg1. These support a separate White-directed checkpoint. The eighth move remains unresolved.

### Which White capture to pursue?

| White choice | Black replies beaten by White | Unresolved replies |
|---|---:|---|
| [8.Bxg2](../bg2/) | 15/20 | a6, Bb7, g5, Nh6, h6 |
| [8.Qxf8](../xf8/) | 2/5 | Qxf1, Qxf2, Qxh2 |
| [8.Qxc8](check-c8.sh) | 2/6 | Rxc8, Qxf1, Qxf2, Qxh2 |

Both queen captures beat **8...Qxg1** and **8...Qxh1**. The White-directed search after **8.Qxc8 Qxh1** found **9.Qxc7**. Its [certificate](h1.gz) takes 68,619 visits to replay. The [two attempts](h1.tsv) include an unsuccessful first pass. The three rows are alternative strategies. Their covered replies cannot be added together to prove 7...Qxg2. We need complete coverage within a single row.

### A proof that transfers

The following two orders reach the same board with the same clock.

- 8.Bxg2 c6 9.Qxc8 Rxc8
- 8.Qxc8 Rxc8 9.Bxg2 c6

[transfer.sh](transfer.sh) starts from the 6,024-node strategy for the first order after ...c6. It matches the interior board, regenerates the strategy at the other history and checks both prefixes. The new tree has 6,022 visits, compared to 6,984 in an independently found tree. Both win for White. This substitution was imported into the running book after checkpoint initialization.

## Reproduction

Use the [week build](../../../README.md) on Linux and fresh output directories. If the White checker tools already exist, skip their build.

```sh
p=bench/deterministic/week/recovery/pawn
b=$PWD/build/white-dag
w=$PWD/build/cluster-bin
bash "$p/nh4/build.sh" "$w" "$b"
bash "$p/last/assemble.sh" "$b" build/after-qxe8
bash "$p/last/check-c8.sh" "$w" "$b" build/c8-replies
bash "$p/bg2/replay.sh" "$w" build/bg2-replies
bash "$p/xf8/replay.sh" "$w" "$b" build/xf8-replies
bash "$p/last/transfer.sh" "$w" "$b" build/c6
bash "$p/last/prepare.sh" "$w" build/xc8
"$w/book" build/xc8/checked.db add <build/c6/swapped
```

For live searches, configure the [resident worker](../../README.md). The White checkpoint uses rank 0. In the supervisor the opposite side gets every fifth attempt. An unset PRIMARY_SIDE retains Black as the primary side.

```sh
PRIMARY_SIDE=white bash "$p/../campaign.sh" "$w" "$owner" build/xc8 0 "$end"
```

To repeat the three trials with the [cluster command](../../../bridge/CLUSTER.md), use fresh run names. The SQLite book grows with use, so later hits can differ.

```sh
q=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5
for n in finalwave finaltwo xcw; do gzip -dc "$p/last/trials/$n.gz" >"$n.jobs"; done
./proof --engine cuda --run first-new --slots 940000 --targets finalwave.jobs white "$q"
./proof --engine cuda --run second-new --slots 3900000 --targets finaltwo.jobs white "$q"
./proof --engine parallel --threads 2 --run retry-new --slots 80000000 --targets xcw.jobs white "$q"
```

## Eight outstanding replies on four machines

[dispatch.sh](dispatch.sh) regenerates the legal Black moves after 8.Bxg2 and 8.Qxf8. It splits the eight gaps from those two snapshots into pairs and replays the supporting trees before seeding the local books. The [bishop archive](bishop.gz) and [additional pawn lines](pawns.gz) include overlapping strategies. For a duplicated history we keep the smaller serialized witness and verify it with both implementations. These counts are full histories, including subtrees inside other proofs.

| Rank | First target | Second target | Checked rows |
|---:|---|---|---:|
| 0 | 8.Bxg2 Nh6 | 8.Qxf8 Qxf1 | 183 |
| 1 | 8.Bxg2 a6 | 8.Bxg2 Bb7 | 5,400 |
| 2 | 8.Bxg2 g5 | 8.Bxg2 h6 | 2,079 |
| 3 | 8.Qxf8 Qxf2 | 8.Qxf8 Qxh2 | 42 |

On a configured Linux worker, set the rank, resident service directory, leaf index, leaf shards and end time as in the [campaign instructions](../../). Use the version of alternatives/renew.sh that reads PRIMARY_SIDE. Ranks 1 through 3 initially used the earlier Black-first policy for one or two attempts before resuming from their checkpoints with White as the primary side. We kept their checked results. No throughput comparison uses this interval.

```sh
dest=$PWD/build/openg2
bash "$p/last/dispatch.sh" "$w" "$dest" "$rank"
PRIMARY_SIDE=white bash "$p/../campaign.sh" "$w" "$owner" "$dest" "$rank" "$end"
```

[gather.sh](gather.sh) checks all three 7...Qxg2 alternatives and a fourth position from 7.Qxc7, independently. Append any number of gzip-compressed verdict files for those immediate replies. The summary columns are full history, legal replies and unresolved histories from the join. A completed 7...Qxg2 strategy also goes through the full 7.Qxe8 assembly. The script rejects unrelated histories. A Black refutation cannot fill a White proof.

```sh
bash "$p/last/gather.sh" "$w" "$b" build/reply-summary
```

## Parallel test on the other seventh move

After **7.Qxc7 Qxa2 8.Rxa2** White now beats **10 of 21** legal replies in the [sibling archive](siblings.gz). In particular, **8...Kd7 9.Qxd7** has 54,269 nodes. The [search log](kd7.tsv) records the win on the twentieth attempt. Next we tested the remaining 12 positions and two more plies, producing 185 [targets](sibling-run/keys). The book covered 17. On the other 168, CPU found 59 proofs and CUDA found 67. The union with the book was 87. The slowest CPU and GPU times were 29.329 and 9.388 seconds, respectively, under concurrent load on four GB10 machines. These are worker times through local replay, excluding transport and final composition. See the [raw measurements](sibling-run/metrics).

Combining those answers gave another direct White win, **8...Be6 9.Rxa7**. The replay reconstructs its 10,274-node tree byte for byte. Eleven replies still lack a White strategy in this line. Neither the individual worker times nor the 87 target outcomes give a time estimate for proving 1.c4.

```sh
r=$p/last/sibling-run
read -r name side mode slots history unused ranks threads <"$r/config"
./proof --engine "$mode" --threads "$threads" --slots "$slots" \
    --run "repeat-$name" --targets "$r/keys" "$side" "$history"
```
