# Testing 7...Qxd2 and 7...Qxg2

The [verified White win](../qxa2/) after 7...Qxa2 leaves two candidate Black replies to 7.Qxe8. Neither closed in these trials. After 7...Qxd2 we have Black wins for four of White's six captures. 8.Nxd2 and 8.Kxd2 remain open. After 7...Qxg2 we have one Black win in four, with 8.Bxg2, 8.Qxc8 and 8.Qxf8 still open. See the [coverage report](coverage). All five of these positions are candidates for Black's next move.

## Measured results on four occupied GB10 systems

| Trial | Target count | Book hits | CPU proofs | CUDA proofs | Checked union including hits |
|---|---:|---:|---:|---:|---:|
| alternates | 733 | 0 | 225 | 294 | 297 |
| alternatesB | 161 | 55 | 22 | 24 | 79 |
| alternatesC | 1,638 | 4 | — | 679 | 683 |

The first batch searched the five missing captures and three more plies, skipping checked positions. CPU and GPU ran concurrently on the same 733 histories. CPU added three answers that CUDA missed. The slowest CPU worker took 22.552 seconds through replay. The slowest CUDA worker took 2.274 seconds through replay. This comparison describes the supplied budgets, CPU thread count and shared machines. It excludes transport, the final merge and the time spent on unsolved ancestors. It gives no opening speedup estimate.

We selected five groups with few remaining gaps and tried a higher budget with the opposite search priority. The last batch pushed one ply deeper with CUDA alone. Reassembly across the archives gave 7,830 histories and 6,647,086 tree nodes. This total includes the [previous follow-up](../) and the new 7...Qxa2 win. The earlier proof and its subtrees can overlap.

## Reproduce

Run on Linux after [rebuilding the Qxa2 result](../qxa2/). The certificate check uses no GPU. It validates the file digests, target membership, complete legal replies, independent replay, coverage and total tree sizes. The metric columns are zero-based rank, new positions, CPU proofs and milliseconds, CUDA proofs and milliseconds, then local worker milliseconds.

```sh
w=$PWD/build/cluster-bin
p=bench/deterministic/week/recovery/pawn/other
bash "$p/replay.sh" "$w" build/refutation build/alternates
```

For new cluster searches use [the worker setup](../../../bridge/CLUSTER.md). The book changes on every successful import. Expect different book hits on rerun.

```sh
q=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5
for n in alternates alternatesB alternatesC; do gzip -dc "$p/$n.keys.gz" >"$n.jobs"; done
./proof --run otherA --slots 7300000 --threads 5 --targets alternates.jobs black "$q"
./proof --run otherB --slots 24500000 --threads 4 --targets alternatesB.jobs white "$q"
./proof --run otherC --engine cuda --slots 7100000 --threads 5 --targets alternatesC.jobs white "$q"
```

[focus.sh](focus.sh) prepares separate checkpoints for the two ranks whose previous campaigns finished. Rank 0 investigates the two d2 continuations, rank 2 the three g2 continuations. Run with the existing resident service and headroom settings from [the worker guide](../../README.md). The other two ranks continue the 7.Qxc7 work.

```sh
bash "$p/focus.sh" "$w" "$dest" "$rank"
bash "$p/../../campaign.sh" "$w" "$owner" "$dest" "$rank" "$end"
```
