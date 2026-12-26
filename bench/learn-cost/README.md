# Learning which antichess proofs to attempt first

**A scheduling result on one six-piece frontier.** Under almost identical aggregate DFPN slot budgets, a learned ordering produced **1,426 checked Black strategies** and an offer-first heuristic produced **617**. The orders shared 375 successful inputs. These are existing table obligations from [1.c4](../../papers/c4-campaign.md). The search builds finite proofs independently. The model only chooses the next job. It cannot settle a position, prune a defense or prove a draw.

## Live test on unseen material families

We froze out-of-fold scores from a previous campaign, switched the move-order seed from 58 to 89, and ran the [same CPU solver](../hard-search/discount.cpp) cold for every dispatched job. No strategy pool or table probe was active. Each fold and arm received two million slots. The next job could spend at most 100,000 or the remaining balance, whichever was lower. Runs stopped below 100 remaining slots. We alternated which arm started each fold.

| Held-out fold | Learned verified | Offer-first verified |
|---:|---:|---:|
| 0 | 183 | 71 |
| 1 | 330 | 186 |
| 2 | 327 | 114 |
| 3 | 234 | 80 |
| 4 | 352 | 166 |
| Total | 1,426 of 1,505 attempts | 617 of 706 attempts |
| Slots consumed | 9,999,959 | 10,000,000 |

A [timed repeat](timing.csv) reproduced the ledger and compressed strategies byte for byte. Summing the five arm intervals gave **15.27 s learned and 10.83 s offer-first**. The learned queue dispatched more than twice as many processes and took longer despite using almost identical slots. These intervals include ordering, process startup, file I/O, search and external replay. They exclude compilation, feature extraction, training and scoring. The timed script took 38.92 s overall. We used one low-priority CPU thread on a GB10 alongside active CPU and GPU jobs. This is a fixed-work comparison. It cannot establish an end-to-end speedup under equal elapsed time.

[Live ledger](live.csv) columns give fold, arm, task ID, slot cap, slots consumed and distinct replay states. Zero states means no accepted strategy in that job. The [bundle](choices.tsv.gz) contains only the corresponding Black moves in UCI and row identifiers. The [separate checker](audit.cpp) regenerates the moves, follows every White defense, checks clocks and cycles, and verifies each replay size. All 2,043 streams passed. A position proved in both arms contributes two streams.

## Model and split

We selected 4,048 Black-to-move FENs from 5,792 internally generated table obligations. Excluding roots with fewer than two legal moves left **3,543 branching tasks**. This avoids counting repeated forced recaptures as distinct scheduling choices. We grouped them by the full multiset of colored piece types. The largest of the 237 material families contained 330 tasks. Assigning families largest first to the smallest fold gave five test sets of 708 or 709. All scores for a given family came from a model trained on other families.

The label is log10 of actual solver slots consumed in a run with a verified strategy. It measures search cost conditional on success with a particular algorithm, budget and move order. It does not measure minimum proof size. Unresolved jobs received no training label and still cost slots in every scheduling evaluation.

[learn.cpp](learn.cpp) fits 64 depth-two regression trees to residuals, with shrinkage 0.1 and at least 20 training examples per leaf. Features use only the board and two plies of legal moves, including reply counts, offers, pawn advancement and material counts. The hand heuristic prioritizes moves offering a capture, then fewer replies. Ties between tasks use input ID. A second baseline fits a straight line to log10 of one plus total legal second-ply replies. The constant baseline predicts the training mean.

## Diagnostics on the archived search records

| Observation set | Verified branching rows | Log10 MAE, constant / linear / trees | Mean fold Spearman, linear / trees | Within-family concordance, linear / trees |
|---|---:|---:|---:|---:|
| [First pass, 1M slots](first-metrics.csv) | 2,748 | 1.168 / 1.165 / 0.900 | 0.022 / 0.524 | 51.3% / 58.7% |
| [Repeat, 100k slots](small-metrics.csv) | 2,535 | 0.890 / 0.890 / 0.689 | 0.000 / 0.559 | 51.1% / 57.2% |

Errors use verified rows only. Concordance compares pairs of unequal verified costs inside the same material family, awarding half credit for tied predictions. These dependent pairs are descriptive. Accuracy within a family is modest and the absolute predictions remain noisy.

We also simulated each order with 10% of each fold's observed total slot consumption. A job crossing that budget earns no credit. Random order averaged 256 shuffles per fold. In the first pass the trees, offer, linear and random orders gave 1,689, 756, 603 and about 278 accepted proofs respectively. In the smaller repeat they gave 1,250, 658, 564 and about 256. These are retrospective comparisons with a separate fit per dataset. Only the live test above applies the frozen first-pass ordering to new searches.

## Limits

The task list is already selected for a table-consistent winning strategy. The prior pass and the lower-cap repeat share positions and search code. Related families can transpose deeper in search. There is no independent opening holdout. More cheap proofs can leave a hard AND node just as unresolved. Test time through replay of an entire held-out parent before using this policy to prioritize openings. Include model and scouting overhead in that test and reserve a quota for expensive branches.

## Reproduce

From the repo root on Linux with Bash, GNU utilities and C++23 (tested with GCC 13.3 on ARM64), regenerate task IDs, replay the live strategies and rerun both cross-validations.

```bash
set -euo pipefail
p=bench/learn-cost
w=$(mktemp -d)
awk -F'\t' '$1=="mustwin"&&!seen[$2]++{print ++n,$2}' \
  proving-c4/rc1/{e5/ba4,h5/rc8,h4}/frontier.tsv >"$w/tasks"
c++ -O3 -std=c++23 "$p/audit.cpp" -o "$w/audit"
gzip -dc "$p/choices.tsv.gz" | "$w/audit" "$w/tasks" "$p/live.csv"
c++ -O3 -std=c++23 "$p/learn.cpp" -o "$w/learn"
for v in first small;do
  "$w/learn" "$p/$v.csv" "$w/$v-scores.csv" <"$w/tasks"
done
```

The [first](first.csv) and [small](small.csv) files list ID, spent slots and checked strategy states without a header. [collect.cpp](collect.cpp) replays each recorded success and requires the original verification receipt. The first-pass binary was an existing native campaign build whose exact compilation flags were unavailable. The records permit fitting and ranking again, but the full first-pass search is not guaranteed bit-reproducible. The smaller repeat uses a fresh build with the explicit flags in [redo.sh](redo.sh). Its 100,000-slot cap and smaller tables can change search behavior. Raw training proofs are not bundled. The live strategies are self-contained.

```bash
nice -n 19 "$p/redo.sh" "$w/repeat"
nice -n 19 "$p/live.sh" "$w/live"
"$p/bundle.sh" "$w/live"
gzip -dc "$w/live/choices.tsv.gz" | "$w/audit" "$w/tasks" "$w/live/live.csv"
```
