# Four-worker 1.c4 optimization experiments

The decision metric is an independently checkable strategy at a chosen parent. A newly scored leaf may support an alternative strategy, eliminate one move, or duplicate existing work. These counts must stay separate.

## Keeping the search supplied

* [Journal refresh](../../c4gpu/early/perflift/HOT.md) fell from 19.19 s to 9.53 s across eight running sessions after warm-up. The restart and graph replay cost 135.39 s on average.
* [Fused scheduling and CUDA sizing](kernelstudy/) preserved the reference ranking in the fixed-size comparison. Wider A and B Kd8 batches then processed 2,014 deep assignments versus 960, with the same arena cap. Signed scores rose from 51 to 58. The d6 job sharing B slowed, and B alone had fewer signed Kd8 results. C and D kept their old Kd8 sizing.
* The [queue reader](priority48/SNAPSHOT.md) now snapshots the published pair of graph files before selection. One rank fell back to its seed in round 273 with the initial short wait. In round 274, after extending the bounded wait, all four submitted 384 tasks and exited successfully. This small observation does not establish the long-run fill rate.
* [Backfill](priority48/backfill.sh) optionally reserves up to 64 tasks for [last replies](leverage/) including transpositions. Install last alongside the ranker and create last.enabled to enable it. On a single four-worker trial, 1,303 distinct tasks ran in 6.056 s and five results passed replay. All five signs agreed with the subsequent graph. Attribution is ambiguous because other searches were also active.

## Recovering existing work

The [destination replay tools](reuseaudit/) mapped existing queued and loose proofs to registered open paths. Two sweeps accounted for 8,443 and 11,200 accepted worker/path pairs. After refresh the following 19,643 pairs agreed with the live signs. Each column counts distinct paths within one worker and search. Different paths or workers can overlap at the board level.

| Worker | d6 paths | d6 mover losses | Kd8 paths | Kd8 mover losses |
|---|---:|---:|---:|---:|
| A | 2,204 | 532 | 2,950 | 189 |
| B | 2,262 | 485 | 2,706 | 273 |
| C | 2,383 | 604 | 1,392 | 254 |
| D | 4,537 | 934 | 1,209 | 358 |

The 3,629 mover losses can serve as one-move witnesses for their parents after history checks. Many parents may already be resolved. The raw private queue is mutable and is not redistributed. The [six two-man certificates](reuseaudit/np.tsv.gz) can be replayed independently.

## CUDA on the CPU probe cohort

[Raw GPU observations](leverage/gpu.csv) use the same target sets as the [CPU study](leverage/README.md). Each task ran once per policy, with material128, counter128, bands128 and negamax128. The observations sum worker times and expansions across policies. The budgets, slot meanings and search policies differ from CPU DFPN. These numbers do not support a CPU/GPU speedup ratio.

| Set | Targets | GPU budget per target per policy | Expanded | Summed reported ms | Signed results | Distinct checked paths |
|---|---:|---:|---:|---:|---:|---:|
| t1 | 45 | 16,000,000 | 336,036,154 | 56,960 | 0 | 0 |
| t3 | 1,132 | 4,000,000 | 2,008,900,421 | 48,798 | 9 | 4 |

The four [certificates](leverage/gpu-proofs.tsv.gz) total 6,725 replay nodes. All four are White wins, the opposite of the signs needed for those routes. The earlier CPU probe found 1 and 18 verified paths respectively. None of the above measurements establishes an additional winning opening.

```bash
d=bench/cluster/critical
w=$(mktemp -d)
c++ -O3 -std=c++20 -I. "$d/campaign/audit.cpp" -o "$w/audit"
gzip -dc "$d/leverage/gpu-proofs.tsv.gz" "$d/reuseaudit/np.tsv.gz" | "$w/audit"
awk -F, 'NR>1{t[$3]+=$2;s[$3]+=$7;m[$3]+=$8;e[$3]+=$9}
  END{for(i in t)print i,t[i]/4,s[i],m[i],e[i]}' "$d/leverage/gpu.csv"
bash "$d/priority48/test-stable.sh"
bash "$d/kernelstudy/test.sh"
```

To repeat the device pilot, run [gpu-probe.sh](leverage/gpu-probe.sh) with a new output path from a configured d6-48 directory per worker. The script reconstructs the measured cohorts from the archived CPU input, using the local seed allocation. The [CPU portfolio](leverage/portfolio.sh) runs independently with an absolute stop epoch and a private tools directory containing seedreach, remap and compact built with HARD_SHORTCUT. It deduplicates by exact path and policy, reserves memory headroom, replays candidates and submits them through the existing importer. A stopped search remains unknown.
