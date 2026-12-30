# Automatic repair found a smaller strategy

After **1.c4 b5 2.cxb5 d6 3.a3 a6** the CPU repair search found a White win with **84,757 expanded nodes**. This saves 16,171 nodes (16.0%) against the [100,928-node strategy](../) selected earlier. Both start with 4.bxa6 and transfer to **3...a5** with that capture en passant. The square and bitboard programs replayed both histories. The two prefixes share a continuation and count as two distinct opening replies. Neither the value of 3.a3 nor the value of 1.c4 follows.

## What was automatic?

The worker began with a private, empty proof library and one target, 3...a6. It had no copy of the previous strategy in that library. The initial [45-step search](../../results/trace) left one gap. A continuation ran into a prefix repetition after [18 completed attempts](trace2). It stopped without publishing a result. Those attempts did leave replayable pieces in the library. After fixing the handling of repeated prefixes, [99 more attempts](trace3) starting from the first graph closed the root. The final phase ran from Unix time 1798590661 to 1798591185, 524 elapsed seconds on a shared GB10 CPU. The logged attempts across all phases sum to 5,545,030,012 expansions. This omits the failing attempt and all engineering work. The experiment included a manual restart, so it cannot establish an unattended time to discovery.

The solver chose the moves. The experimenter supplied the target, budgets, profiles and restart. The [final report](report) records a win with zero remaining gaps. No CUDA or language model supplied any proof in this experiment.

## Regeneration

From the root of the repository, after [building the worker](../../), run

```sh
d=bench/deterministic/week/shortcut/automatic
JOBS=4 bash "$d/rerun.sh" "$PWD/build/week-check" build/rebuild-a3
```

Use an unused output directory. A second GB10 regenerated the certificate byte for byte from an empty library. The 36 jobs reported 1,191,734,149 expansions and 114.916 summed search and extraction seconds with four concurrent processes. [Targets](targets) lists 36 selected CPU searches in ingestion order. Each line gives history, slot limit, profile and scale. The compressed layout records 442 paths with zero visit counts, without outcomes. The script fills an empty library from the searches, runs zero new search steps over that layout, requires byte identity with the compressed reference after decompression and checks both histories independently.

Selecting only jobs whose starting histories appeared in the final strategy missed a necessary proof. Different move orders reached a shared board. A repeated source also supplied a smaller witness for an existing position. Keeping only the first row per history inflated the result. Regeneration therefore retains alternative sources, rechecks transpositions and selects the smaller valid witness. These are selected reconstruction jobs, so their cost cannot be compared directly with the full discovery run.
