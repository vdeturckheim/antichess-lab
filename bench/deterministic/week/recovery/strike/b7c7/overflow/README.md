# Recover a 210,734-node Black strategy after 10...Rh2

One of the 31 requested histories from the [10...Rh2 investigation](../) defeated a **specific White continuation**. Black wins after the following moves.

```text
1.c4 Nc6 2.Qb3 Nb4 3.Qxb4 d5 4.cxd5 Qxd5 5.Qxb7 Qxg2
6.Qxa8 Qxh2 7.Qxc8 Qxf2 8.Kxf2 g5 9.Rxh7 Rxh7 10.Qxe8 Rh2
11.Qxe7 Rxf2 12.Qxc7 Rxf1 13.Qxa7 Rxc1 14.Qxf7 Rxb1
15.Qxg8 Rxa1 16.Qxf8 Rxg1 17.d4 g4 18.Qc5 g3 19.Qa5 Re1
20.Qxe1 g2
```

The [certificate](child.zst) proves a loss for White to move. Rebuilding three ancestors shows 19.Qa5 loses to 19...Re1. This leaves other White moves open. The alternative 78-target batch returned no verified results.

## CUDA failure and fix

The worker handling [eight targets](requests) originally exited on certificate overflow. One root exceeded its 131,072-node slice. Its position in the batch was 7 counting from zero. The [updated service](../../../../../../../tests/batch.cu) first copies all complete sibling strategies to host memory. It then packs an oversized strategy alone using the existing output buffer, preserving absolute tree indices. Its maximum retry size is the smaller of the entire buffer and 1,048,576 nodes. A second overflow leaves that root unresolved. The service never submits partial moves for replay.

The production [retry](repacked.times) used counter128 at 39M slots per request. It reported 46,428,209 expansions, 5,338.58 ms in service and 6,960 ms for the [worker](worker.times) including its external checks. Repeating the request recovered the same proof size in 5,318.71 ms of service time. Seven other positions remained open. These timings include concurrent load.

## Replay

From the repo root, after building the [week tools](../../../../), run the following without a GPU or tables. The optional third argument is the absolute path to a running GPU service with the patch and at least 312M slots.

```sh
p=bench/deterministic/week/recovery/strike/b7c7/overflow
w=$PWD/build/cluster-bin
bash "$p/replay.sh" "$w" build/oversize-replay
```

The [small test](../../../../../experiments/device/overflow.sh) forces a four-node export limit, then allows 192 nodes on retry. With the existing private leaf index and shards configured as in the [device study](../../../../../experiments/device/), run

```sh
d=bench/deterministic/experiments/device
bash "$d/service.sh" build/repack mini-overflow
bash "$d/overflow.sh" "$w" build/repack build/repack-test
```

The [two consecutive requests](small.csv) reproduced the same 13 verified roots each. The [service log](small.log) records two oversized proofs left unresolved per request. The test checks that no incomplete proof was emitted and that the same process survived both calls.
