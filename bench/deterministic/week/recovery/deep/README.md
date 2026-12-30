# A zero-gap search that still needed 98 answers

The [6.Na3 plan](../knight6/) through 8.Ra1 Bxa3 9.bxa3 Qg5 10.e4 reached a checkpoint that reported zero gaps even though the root had no certificate. The independent verification rules kept the outcome unresolved.

The CPU traversal stopped at every history of 205 characters or more. A normal 51-ply history already reaches that length, and a promotion can reach the cutoff earlier. We traced **39 interrupted paths** in [the affected proposal](boundary). Their deeper descendants were still in the saved graph. With the limit removed we found [98 distinct unresolved histories](requested). The worker could resume from its existing book and graph.

| Same checkpoint, zero search steps | Graph histories | Book hits | Listed gaps | Root result |
|---|---:|---:|---:|---|
| [Before](before) | 139,786 | 31,604 | 0 | Unknown |
| [After](after) | 139,786 | 31,604 | 98 | Unknown |

The two nine-column reports give history, goal color, search steps, sign, proof size, gaps, graph size, library hits and insertions. They come from the same archived round on a live worker. The private book continued to receive checked results.

## Changes

The CPU repair queue now checks safety and terminal status without a character cutoff. A nonterminal safe root with neither a result nor an unresolved leaf fails the run. The [resident GPU scout](../../gpu/scout.cpp) sends a short label and FEN to the GPU while keeping the complete history for CPU verification. Its callers can therefore send longer histories. The separate fixed-size CUDA recovery pass retains its own input bounds.

The first [GPU probe](rounds.tsv) grouped 98 histories into 95 positions. It returned [seven full certificates](proofs.zst), all **longer than 209 characters** at their roots. Both verifiers confirmed Black wins covering 4,071 tree visits. All seven arrived in the 960,000-slot pass. The two higher budgets returned no more certificates. Unanswered histories remain open. This experiment gives no result for 10.e4.

## Reproduce

Use the [week tools](../../build.sh) on Linux. The following tests use no GPU or private book. The regression from [test-deep.sh](../../routes/test-deep.sh) failed against the previous binary on all four machines and passed after the patch.

```sh
p=bench/deterministic/week/recovery/deep
w=$PWD/build/cluster-bin
bash "$p/replay.sh" "$w" build/check-deep
bash "$p/../../routes/test-repeat.sh" "$w"
bash "$p/../../routes/test-repair.sh" "$w"
```

To rerun the GPU pass with a configured resident service, choose a fresh scratch directory. These runs shared the hardware with other jobs.

```sh
"$w/check" --positions <"$p/requested" |
    awk '{print $0"\t"($3=="b"?1:-1)}' >build/long-tasks
SCOUT_PARENTS=0 SCOUT_POLICY=negamax128 \
    "$w/scout" "$owner" "$w/check" "$w/bits" build/long-run \
    960000,6400000,22300000 <build/long-tasks
```
