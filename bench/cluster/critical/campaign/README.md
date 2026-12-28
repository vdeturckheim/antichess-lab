# Reusable opening search with feedback

The [first d6 sample](../../../../proving-c4/d6/) is independent of the private search database. The full campaign needs the [resident worker setup](../SERVICE.md), a compact archive, an indexed leaf database, and the existing adaptive worker. All paths and endpoint configuration remain private.

## Decisions and feedback

Each of four ranks owns different White choices. Each wave explores new children and then spends a larger budget on registered positions. Both phases use the same ranking policy. The original ranker, the [attacker-oriented ranker](attack.cpp), a more aggressive weighting of forced moves, and a fourth policy estimating the number of ancestors settled by each outcome compete within each of four budget classes. A Black win needs an answer to every White choice. The ranker prefers Black plans where a White win looks expensive. Its path estimates can miss transpositions and never change a result.

[The controller](govern.sh) records one row per observed completed wave in methods/rewards. Columns are wave number, policy number, elapsed seconds, previously open positions resolved, assembled parent results among them, resolutions at seed depth or one move below, and seed resolutions. Rows count each exact FEN once within the wave. Time includes contention, checkpoints and pacing. The score uses 0.02 per resolution, plus 1 per joined result, 10 per shallow result and 100 per seed. These weights are experimental. It compares the logarithm of one plus points per minute with an exploration bonus over the last 96 rows, grouped by wave modulo four. Scheduled exploration keeps every policy eligible. Waves share the work of their predecessors, so a reward difference cannot by itself establish speedup.

For a different opening, generate legal seed paths prefixed with x. Use the seed key length for WIDTH and export TARGET_WHITE=1 if seeking a White strategy. For variable-length seeds, group by a common prefix length and review the depth weights. Reset the per-run feedback directory and keep prior measurements for comparison. Test promising policies on identical held-out positions through replay. The supplied audit.cpp restricts the prefix to this study.

## Launch and recovery

Use a private focus/lane containing the 120-root service and loop120. This is [adaptive.sh](../../../c4gpu/early/adaptive.sh) with 1,600 waves, 120 deep positions, a 46,000,000 KiB available-memory check and snapshots every 15 waves. The four live ranks use widths 49, 49, 17 and 17. Keep the native selector at focus/rank and the compact cache builder at lane/share2/build. Set REPO to an absolute source tree, RANK from 0 to 3, END to the absolute Unix deadline and WIDTH as above. From focus/lane, run once on each worker.

```bash
d="$REPO/bench/cluster/critical/campaign"
bash "$d/prepare.sh" "$REPO" "$RANK"
nohup bash watch.sh "$END" d6-48 >../d6-48/watch.log 2>&1 </dev/null &
nohup bash watch.sh "$END" lane "$WIDTH" >watch.log 2>&1 </dev/null &
(cd ../d6-48 && nohup bash "$d/library.sh" "$END" >library.log 2>&1 </dev/null &)
```

The supervisor waits for the existing adaptive lock and resumes completed splits without replacing proof journals. It stops scheduling at the deadline or when storage guards or STOP48 intervene. A running batch can finish after the deadline. The loop48 variant raises the wave ceiling and snapshots every 100 waves. The d6 process sleeps six seconds between waves when pace6 exists in its working directory. Fresh setup creates this flag for zero-based ranks 1 and 3. On older installations check the generated loop48 for an unconditional pause. The two searches share the same CUDA socket. If extending the existing RDMA queue, export the same private HOSTS on all ranks and run `bash "$d/extend.sh" "$RANK" "$START" "$END"` with a common START after the previous exchange stops. The supervisor cannot recover a powered-off machine.

## Reuse

[library.sh](library.sh) runs the existing [subtree builder](../../cache/build.cpp) every ten minutes on the worker's append-only journal. The index is disposable. [probe.sh](probe.sh) bypasses a busy index and checks candidate strategies before forwarding misses to the shared archive. A hash hit alone cannot certify anything. The new opening must also pass its own full-history replay. Keep the journal, all.tsv, seed, joined proofs and policy records. For another opening, rebuild a compact index against a consistent immutable copy of the journal and its original all.tsv. Never mix byte offsets from different journals.

For a shallow snapshot run `bash "$d/freeze.sh" NEW_DIRECTORY` from focus/d6-48. Check the archive with audit.cpp before use. The live JSON lift has a 1.5-million-node assembly limit and the batch path encoding has a length bound. A failed composition or search cutoff leaves the result unknown. Larger strategies may require a separately verified DAG.

## Ancestor propagation experiment

Run `bash bench/cluster/critical/campaign/check-closure.sh` on Linux. Policy 3 sets CLOSURE=1 for both phases. For each open path it tracks the number of ancestors that would be settled immediately if the mover won or lost. A loss settles the parent as a win. A win settles the parent as a loss only if this is its last unresolved move. At a branching point we charge the logarithm of the outstanding reply count to the side needing every reply. The ranker takes the more promising of the two outcomes, with penalties for depth and repeated unsuccessful visits. It retains per-seed allocation and exact FEN deduplication. This estimate ignores certificate assembly limits and history conflicts. Only the verifier can settle a node.

On the four d6 workers, compare rows with policy 3 against contemporary waves of the same budget class using methods/rewards. Report shallow resolutions separately. Shared caches and uneven frontiers make this observational. The rollout keeps existing waves and ranker feedback intact.

## Retry control for deep batches

The d6 loop fixes mode and budget by wave modulo four. In the [refill filter](refill.cpp) each deep selection checks the previous 16 completed opportunities in that class within 64 waves. A repeated exact FEN goes to the back of the batch. Spare slots go to open paths at most 20 move-encoding characters beyond the seed, with a first pass across distinct third-move pairs. A shortage restores deferred picks. Different modes remain eligible. A matching FEN may have a different repetition history or a more useful cache on the second attempt, so this temporary preference never supplies a proof or drops a branch from the graph.

Use this filter only with the fixed d6 schedule. Touch refill.stop in the worker directory to disable it. Run `bash bench/cluster/critical/campaign/check-refill.sh` for synthetic checks. The methods/refills log records wave, deferred count and replacement count. To independently check actual scheduled rows, run `bash "$d/audit-refill.sh" FIRST COUNT` from a worker. Each row gives wave, deep assignments, exact same-class repeats in the prior 64 waves and paths with at most 41 key characters. The last metric includes paths through Black's fifth move.

The first two completed batches per worker redirected 150 of 960 assignments. The new batches contained no same-class repeats against those prior windows. This measures scheduling behavior only. Concurrent work, different subtrees and evolving caches complicate comparisons of proof time.

## Filling reserved CUDA slots

The d6 worker has a fixed four-wave budget cycle. With the fill-arena flag, the scheduler ranks 180, 450, 257 and 120 positions respectively at 10M, 4M, 7M and 15M slots per position. This is enabled only for the 1.8 billion slot resident allocation and the original d6 width and batch parameters. Prior splits are preserved. An archive hit can reduce the number of roots reaching CUDA. Remove fill-arena to revert the next selection.

Run `bash check-arena.sh` from this source directory to test sizing and fallback. In a d6 worker with the updated rank.native, copy methods/current to fill.before and create fill-arena. After one full cycle on each side run `bash "$d/arena-sample.sh" A` with the appropriate label. The script drops the transition wave, checks GPU capacity and confirms each assigned row has a score. It assumes the existing fixed mode rotation.

Across the [first 16 completed waves on each side](arena.csv), 1,920 → 4,028 deep assignments took 325 → 344 summed worker-seconds. GPU deep expansions rose from 1.78 to 3.37 billion. Deep assignments per second rose 1.98×. Total parent joins across both stages rose from 48 to 60, an 18% increase per worker-second. Neither sample closed a seed or its immediate child. The additional six-second pause on B and D was still in place during these windows.

This short comparison covers different frontiers, ranking policies and contention. The parallel Kd8 workers underwent isolated verification benchmarks and restarts during the trial. The figures cannot predict time to proof or establish a causal increase in parent closures. The two independent starting points do not permit multiplying these ratios by earlier speedups.

After collecting these samples we disabled the six-second delay on B and D. Their existing loops predated the pace6 switch. All four current loops now check that flag at the wave boundary. For a freshly prepared worker, remove pace6 to reproduce the unpaced setting. This separate change is excluded from the table above.
