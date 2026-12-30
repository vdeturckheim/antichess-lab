# Two Black wins after 8...Bxc5

In the line **1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 Nb4 5.Qxd7 Kxd7 6.Nc3 Nxa2 7.Nxa2 e6 8.c5 Bxc5**, Black can now meet **14 of the 18** legal replies. The [earlier count](../) was 12. The missing moves are 9.b3, 9.d4, 9.Kd1 and 9.e3. The separate 8.Nb4 branch also remains open.

| Move | Winning answer | Replay nodes | Certificate |
|---|---|---:|---|
| 9.Nh3 | 9...Bxf2 | 357,909 | [g1h3.zst](g1h3.zst) |
| 9.h4 | 9...Qxh4 | 346,561 | [h2h4.zst](h2h4.zst) |

The workers finished both roots in round eight of the [campaign](../prepare.sh). The last CPU repair passes together reported 665,905,067 expansions in 25 attempts. GPU workers and earlier rounds contributed to shared books during search. The final CPU traces cannot measure how much either processor contributed to the proofs.

The TSV files give completion time in Unix seconds, round, history, requested color, steps, mover result, proof size, remaining gaps, graph size, library hits and insertions. A zero result means unresolved. Each trace records the last round's attempted history, slot cap, profile, scale, height, expansions, retained trees, pending leaves and cumulative library hits.

Run the following with [the Linux tools](../../../build.sh) and a fresh directory. It replays the original evidence and both additions in two implementations, generates the legal moves from the opening history and checks the exact set still missing.

```sh
p=bench/deterministic/week/recovery/king6/ninth
bash "$p/replay.sh" build/cluster-bin build/after-bxc5
```
