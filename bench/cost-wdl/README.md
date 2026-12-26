# Can outcome estimates help predict proof cost?

The [existing cost scheduler](../learn-cost/) covered 1,487 distinct roots across two search seeds. Adding network predictions raised this to **1,517**. The augmented scheduler used slightly more time. This small coverage gain under a fixed work limit does not justify a change in the default scheduler.

| Move seed | Cost model | Cost model plus network | Folds improved |
|---|---:|---:|---:|
| [89](89/live.csv) | 1,426 / 1,505 | 1,461 / 1,540 | 3/5 |
| [201](201/live.csv) | 1,485 / 1,565 | 1,510 / 1,590 | 3/5 |

Counts are independently verified Black wins divided by attempts. The same position can occur under both seeds. Results reproduce known six-piece obligations below 1.c4. All 5,882 successful streams passed external replay. A failed attempt leaves the outcome unknown.

## Matched comparison

Both arms used the same five folds of 3,543 branching Black-to-move roots, with entire material families held out. We fit the cost regression using verified jobs from the other folds. The augmented version also gets five features from the [frozen smaller-board predictor](../neural-next/), trained on three through five pieces. It sees the estimated win and draw probabilities at the root, then the best score, the gap to the runner-up and the mean over all moves. Each score estimates the opponent's loss probability minus win probability. [Implementation](augment.hpp). Predictions never prune or settle a position.

Each arm had two million DFPN slots per fold, with a maximum of 100,000 per position. Searches had no access to tables or stored proofs. The baseline reproduced the original seed-89 ledger exactly. The arms alternated starting order by fold. Summed intervals were 8.77 vs 8.93 seconds for [89](89/timing.csv) and 8.39 vs 8.62 for [201](201/timing.csv) on a shared GB10. They include process dispatch, search and verification but exclude fitting, scoring and neural inference during feature extraction. These timings cannot establish an end-to-end advantage. The two seeds reuse the same ranking and positions. More cheap proofs do not guarantee a finished parent.

## Reproduce

On Linux, from the repository root with Bash, GNU utilities and C++23, verify the published bundles and rerun into a fresh directory.

```bash
set -euo pipefail
bash bench/cost-wdl/check.sh
out=build/cost-wdl
mkdir -p build
bash bench/cost-wdl/run.sh "$out"
for seed in 89 201;do
  diff "bench/cost-wdl/$seed/live.csv" "$out/$seed/live.csv"
  cmp "bench/cost-wdl/$seed/choices.tsv.gz" "$out/$seed/choices.tsv.gz"
done
```

The ledger and stream formats follow the [original experiment](../learn-cost/). The replay checks strategy legality, per-fold slot limits and root IDs. Rerunning the searches also checks that scheduling reproduces the recorded order.
