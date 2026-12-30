# The remaining 16.Nh3 line

The [18.Bc8 follow-up](bc8/) raises the total to **11 of 15**. The [knight study](knights/) covers 21 of 24 continuations after the two remaining knight offers.

After [15...Rh5](../na3/), **16.Nh3 Rxh3 17.gxh3** reaches another Black choice. We tested **17...Kd8**. Black wins against **10 of 15** White replies in this archive. [18.Nc3, 18.Na3, 18.Bc8, 18.Be2 and 18.Bf1](open) remain outside the set. Other Black choices on move 17 have separate obligations.

Eight [small trees](trees) came from a CUDA scout using the counter128 policy and budgets 127000, 766000 and 2560000. A direct CPU search with three-piece exits proved [18.Bb5](bb5.sign) in 103,861 states using profile 13, scale 6, 11.8 million slots, 10.5 million completion steps and five-piece pruning.

The hard case was **18.b7**. The [five-piece proposal](plan.zst) contained 1,850 lines. We split it at a limit of 420, then assigned [44 jobs](jobs) below this reply to four workers. The splitter also generated obligations for the other 14 replies. We kept only the b7 inputs here and required every one to pass. The assembled [proof](result.tsv) has 292,619 states, 163,302 Black decisions and a maximum depth of 112 more plies.

## Reproduce

Use the [parent setup](../#reproduce-on-linux). The replay regenerates the partition at the position after 17...Kd8, checks the 44 assignments, reconstructs the proof and enumerates all legal White moves. No table or GPU is required. [Replay time](replay.time) was 6.73 seconds.

```bash
bash "$d/nh3/replay.sh" "$t/tools" "$t/nh3"
```

For fresh searches, run each rank 0 through 3 with the pilot and local WDL files. The recorded costs include just the work on b7.

```bash
export PROFILES='3.13.6.8700000.5 3.14.5.22800000.5 4.14.6.11200000.5'
export STEPS=10200000
bash "$d/work.sh" "$t/pilot" black "$d/nh3/jobs" "$rank" "$t/pawn-$rank"
```
