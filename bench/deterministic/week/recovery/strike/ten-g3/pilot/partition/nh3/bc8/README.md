# Black wins against 18.Bc8

After **16.Nh3 Rxh3 17.gxh3 Kd8 18.Bc8 Kxc8** Black can force a win. The [checked strategy](result.tsv) has 2,397,485 distinct states, 1,491,059 Black decisions and at most 160 more plies from 18.Bc8. Together with the [earlier proofs](../), Black now covers **11 of 15** eighteenth moves. [18.Na3, 18.Nc3, 18.Be2 and 18.Bf1](open) remain. We still need a result for 16.Nh3 to resolve the position after 15...Rh5.

## Which part took work?

We started with a [1,896-line proposal](plan.zst) for the position after 17...Kd8, with five-piece exits, profile 14, scale 5, 26.7 million slots and six-piece pruning. Direct completion stopped at line 118. Splitting at 420 lines gave [24 subproblems](jobs) under 18.Bc8. Twenty-two completed on the first set of runs. The two remaining positions followed **19.Nd2 d5**. At a threshold of 24 lines the [20.Nc4 position](deep3) generated 24 jobs and the [20.Nf1 position](deep5) generated 48. Only job 22 under 20.Nc4 resisted the next pass. It starts after **20...dxc4 21.b7**.

All four fresh searches on that job succeeded. Each used the same history and six-piece pruning. The [rank 2 strategy](retry.zst) is the one used in assembly. Changing several parameters together prevents attributing the timing difference to any single setting. Time includes both replays. Each rank folder contains the request, result and GNU time output.

| Rank | Exit pieces | Profile and scale | Seconds | States |
|---|---:|---:|---:|---:|
| [0](rank0/) | 3 | 13, 6 | 7.79 | 28,089 |
| [1](rank1/) | 4 | 14, 6 | 42.17 | 2,104,302 |
| [2](rank2/) | 3 | 14, 5 | 4.86 | 37,355 |
| [3](rank3/) | 4 | 13, 6 | 50.43 | 2,190,120 |

## Reproduce

Use the [partition setup](../../#reproduce-on-linux). The archive script rebuilds both splits, checks the chosen replacement at the correct history, reconstructs both children and the parent, replays both ways and enumerates all legal White replies. It needs no endgame files. The [original replay](replay.time) took 66.24 seconds.

```bash
b=$d/nh3/bc8
bash "$b/replay.sh" "$t/tools" "$t/bc8"
```

For fresh discovery with the local WDL directories, repeat the following for each rank 0 through 3. Jobs file row numbers start at one. Job 22 is the only row replaced during replay.

```bash
export PROFILES='3.13.6.8700000.5 3.14.5.22800000.5 4.14.6.11200000.5'
export STEPS=10200000
for f in jobs deep3 deep5;do
    bash "$d/work.sh" "$t/pilot" black "$b/$f" "$rank" "$t/bc8-$f-$rank"
done
export PILOT_SIDE=black PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1
read -r key pieces slots steps profile scale <"$b/rank$rank/request.tsv"
bash "$p/run.sh" "$t/pilot" "$key" "$t/retry-$rank" "$pieces" "$slots" "$steps" "$profile" "$scale"
```
