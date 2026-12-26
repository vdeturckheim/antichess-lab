# Does transposition-table indexing change a proof search?

In the default `Dag::find`, the value before the first piece multiplier contains

```
side[0] XOR (side[1] * constant) XOR depth XOR pieces[Pawn]
```

All White pawns occur in both `side[0]` and `pieces[Pawn]`. They cancel bit for bit. At equal depth, positions differing only in White pawn locations map to the same slot. The table checks the full board before sharing a result, so a collision can evict an entry but cannot by itself produce a false proof.

The opt-in flag `-DANTICHESS_MIXED_TT` mixes the two occupancy masks and six piece masks separately with distinct offsets and the SplitMix64 finalizer. The key also accounts for turn, en passant and layer. The existing full-board and layer checks are untouched. When compiled with `-DTRANSFER`, the index deliberately omits the layer to allow the existing cross-layer logic. The benchmark below leaves `TRANSFER` off. This is a comparison of two complete index functions. It does not isolate the contribution of a single change.

## Reproduce

On Linux AArch64 with Bash, GCC 13 or equivalent, GNU time, taskset and about 7 GiB per worker, run from the repository root.

```sh
bash proving-c4/mixed-tt/verify.sh
CORES="15 16" bash proving-c4/mixed-tt/run.sh
```

The first command checks the supplied Black strategy without rerunning the search. The second compiles both variants, runs their built-in threshold tests, then runs each position twice per variant in baseline/mixed and mixed/baseline order on the same pinned CPU. Adjust the space-separated core list to fit your host. The script defaults to one worker on CPU 0. Output goes to `build/paired-tt/` unless overridden by `OUT`.

The six [positions](positions.tsv) start two plies after [17...Nxa6](../nxa6/). The subset was chosen for exploration, with the first case already known to be a Black win. It is too small and selective to support a general performance claim. All six searches target Black with a cap of 228 million stored arcs, 2²² main and closed slots each, reset layer 24, scale 5, slack 3 and deterministic move ordering. Strategies are checked independently by `bench/hard-search/check-dag.cpp`. The search uses no proof database.

## Interpretation

[Measurements](results.csv) come from a GB10 AArch64 host with GCC 13.3 and concurrent searches on other cores. Memory bandwidth and power were shared. Interpret timing as descriptive. Each `elapsed_ns` spans the solver launch through independent replay, or the end of the budget-limited attempt if unresolved. Compilation is excluded. `rss_kib` is peak solver RSS. `expanded` and `arcs` are search work. `expanded_tree` is the replayed strategy size with repeated subtrees counted per path. `loss` is a loss for the side to move, White. Zero strategy counts on `unknown` mean no certificate. The checker’s `quiet_bound` conservatively includes the next zeroing move.

## Results

The mixed index found the Black win after 18.h3 b2 on both runs. It used 58,531,041 arcs and replayed 21,014 distinct states. Both baseline attempts exhausted 228,000,000 arcs. The separately assembled strategy in [nxa6](../nxa6/) is smaller and begins one ply earlier. No direct search in this experiment certified positions 2–6. In particular, position 4 was solved separately by splitting subproblems and merging strategies.

| ID | Moves after 17...Nxa6 | Baseline mean seconds | Mixed mean seconds |
|---:|---|---:|---:|
| 1 | 18.h3 b2 | 21.20 | **12.56** |
| 2 | 18.h3 b5 | 30.47 | 49.60 |
| 3 | 18.h4 Nb8 | 35.59 | 51.67 |
| 4 | 18.h4 Nc7 | 31.73 | 50.33 |
| 5 | 18.h4 b5 | 33.78 | 51.66 |
| 6 | 18.h4 Bd7 | 31.83 | 49.32 |

Only the bold cell reports time to independently verified proof. The others are elapsed times to budget exhaustion. Summed across IDs 2–6, both variants used 1.14 billion arcs per pass. The mixed index raised hits from 213,578,832 to 290,699,298 and reduced expansions from 924,419,744 to 847,009,135, but elapsed time increased from 163.39 to 252.58 seconds. These results favor testing indexing as a search diversification option. They do not justify changing the default.

The [slot probe](probe.cpp) uses the production lookup on the two positions after 18.h3 b2 and 18.h4 b2. It inserts both and looks up the first again. The original index evicts the first entry. The mixed index retains it. Both distinguish the boards correctly.
