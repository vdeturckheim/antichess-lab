# Scheduling complete antichess parent proofs

Can a model trained on individual Black jobs help when **every White reply must be covered**? We used genuine White-to-move positions from the [1.c4 table frontier](../../papers/c4-campaign.md). Each parent is an independent proof target. No artificial sibling groups were constructed. Resolving a parent removes one table dependency and leaves the opening verdict unchanged.

**Learned scheduling finished 41 distinct parents, compared with 30 for the hand heuristic. Offer-first found the first proof sooner.** The orders overlapped on 24 parents, giving 47 distinct strategies at the level of parent IDs. Their legal reply counts were two for 23 parents, three for 14, four for nine and five for one.

| Metric | Learned | Offer-first |
|---|---:|---:|
| Median time to first completed parent across 15 trials | 461 ms | 125 ms |
| Parent attempts across trials | 693 | 815 |
| Child searches | 1,003 | 1,017 |
| Complete parent proofs, counting repeats | 117 | 83 |
| Child strategies replayed inside complete proofs | 323 | 193 |
| Mean setup per trial | 419 ms | 2.66 ms |
| Elapsed seconds including final overrun | 37.93 | 37.94 |

The learned order finished more parents in six paired trials, fewer in three and tied in six. The difference was concentrated in fold 4, which accounted for **29 of 34** additional completions. Across folds 0–4 the counts were 3, 20, 12, 20, 62 for learned and 3, 20, 19, 8, 33 for offer-first. With three move orders per fold these counts include repeated positions. They offer little evidence for generalization to other openings.

The choice depends on the deadline. By 500 ms, offer-first had completed 47 groups and learned 16. By 1,500 ms, learned led 76 to 72. These intermediate counts are retrospective cuts of the same trials. All 30 trials completed at least one full parent.

## Which positions count?

The frontier has 5,792 internally generated positions. A parent must have White to move, fresh clock, no en passant target, at least two legal moves, and unchanged material after **every** move. This leaves 764 real parents from 31 distinct colored material multisets. Capture and promotion parents are excluded wholesale so every sibling shares its parent's held-out material. The test still allows pawn advances, en passant responses to a double push, and subsequent captures and promotions. Every legal reply is always required.

We assigned material families largest first to the smallest of five folds, with 152–153 parents per fold. The [original Black training records](../learn-cost/first.csv) contain no White parent. For each test fold we exclude all training positions with any held-out material, including potential immediate children. Deeper transpositions remain possible. All inputs come from one opening and were selected upstream as winning table obligations. They are a test of extracting finite strategies, not of classifying unknown game values.

## Scheduling rules

Both arms rank whole parents, then search the legal White replies in identical array-generator order. Failure to produce any one subproof abandons that parent for this trial. A worker starts a fresh DFPN process for each child, with a 100,000-slot cap. A child returning no accepted proof is unresolved, never a draw or loss. Strategies are never imported across jobs.

* **Offer-first.** Each nonterminal child costs 100,000 plus the fewest replies to a Black move offering a capture. If there is no such move, add 1,000 plus the minimum reply count instead. Summing these scores prioritizes parents with fewer nonterminal children, then better immediate offers.
* **Learned.** Fit [the same 64 shallow trees](../learn-cost/learn.cpp) to log10 search slots used by replayed wins outside this fold. Each nonterminal child's scheduling cost is 2,000 plus ten raised to its prediction, summed across siblings. The constant is a heuristic allowance for process overhead. It was not calibrated against these results.

The estimators see only features derived from positions and legal moves when scoring children. Terminal children have zero scheduling cost in both arms and still require proof. Neither arm may skip a difficult defense. The fitted cost is conditional on historical success and can be misleading for jobs that tend to exhaust the cap.

## Timing and evidence

Each of 15 matched pairs uses the same fold and move-order seed (89, 120 or 151) under a 2.5-second monotonic deadline per arm. The order of arms alternates. The timer includes fresh model fitting, recomputed features, ranking, job launches, search and independent replay. Loading the common records, partitioning, compilation and the final archival flush are outside. A final search may run past the deadline. Only a complete group verified on time earns credit. CPU work ran at low priority on one GB10 alongside other active jobs. We did not measure energy.

The proof for a parent is a White node with one independently checked Black strategy per move. Each child starts with the true post-move clock. We reject any child strategy that can return to the parent, including a board with a changed en passant flag, in addition to the [usual cycle, clock and legality checks](../hard-search/check-dag.cpp). Sibling strategies may choose differently at a transposition reached through different histories. There is no assumption of a shared memoryless strategy or minimal proof size.

## Reproduce

From the repository root on Linux with Bash, gzip and C++23, regenerate task IDs and audit [the recorded trials](trials.csv), [dispatch ledger](jobs.csv) and [finite strategies](wins.txt.gz). The audit regenerates every legal White reply and checks the corresponding Black choice stream. It validates the recorded counts against timestamps, but cannot independently certify timing. Each trial's elapsed microseconds start at zero. A ledger row with partial child coverage contributes no proof.

```bash
set -euo pipefail
p=bench/learn-parent
w=$(mktemp -d)
awk -F'\t' '$1=="mustwin"&&!seen[$2]++{print ++n,$2}' \
  proving-c4/rc1/{e5/ba4,h5/rc8,h4}/frontier.tsv >"$w/tasks"
c++ -O3 -std=c++23 "$p/audit.cpp" -o "$w/audit"
gzip -dc "$p/wins.txt.gz" | "$w/audit" "$w/tasks" "$p/trials.csv" "$p/jobs.csv"
awk -f "$p/summary.awk" "$p/trials.csv" "$p/jobs.csv"
```

To collect new wall-time measurements, run the following. Which proofs finish in time will vary.

```bash
nice -n 19 "$p/run.sh" "$w/new"
gzip -dc "$w/new/wins.txt.gz" | "$w/audit" "$w/tasks" "$w/new/trials.csv" "$w/new/jobs.csv"
```
