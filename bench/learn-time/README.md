# Does learned scheduling still help on the clock?

[The earlier study](../learn-cost/) compared equal DFPN slot allowances. It credited more proofs to the learned order and also measured a longer elapsed time. Here we give each order **2.5 seconds per held-out material fold**, including fresh training for the learned arm.

The learned order produced **4,334 verified jobs versus 3,395** for the offer heuristic (+27.7%) across 15 paired trials. It led in 14 pairs. In the exception, fold 2 with seed 89, the offer heuristic led 390 to 315.

| Move order | Learned on time | Offer on time |
|---:|---:|---:|
| 89 | 1,422 | 1,230 |
| 120 | 1,455 | 987 |
| 151 | 1,457 | 1,178 |
| Total | 4,334 of 4,595 issued | 3,395 of 3,948 issued |

A task ID can recur across three move orders. Counting each ID once, learned ordering covered **1,539** roots and offer-first covered **1,405**. They shared 937, so the combined set contains 2,007 distinct checked roots. These are reproductions of existing obligations. They do not establish a new opening verdict.

### Training cost changes the answer at short budgets

Mean setup time was 371.45 ms learned and 3.11 ms offer-first. The offer order led at the first half-second. The table reads earlier checkpoints from the same trials. These are descriptive cuts of the ledger, not additional experiments.

| Time allowed per trial | Learned jobs verified | Offer jobs verified |
|---:|---:|---:|
| 0.5 s | 422 | 662 |
| 1.0 s | 1,622 | 1,371 |
| 1.5 s | 2,691 | 2,103 |
| 2.0 s | 3,517 | 2,765 |
| 2.5 s | 4,334 | 3,395 |

The credited budget was 37.5 s per arm. Measured trial intervals including final overruns totaled 37.718 s learned and 37.633 s offer-first. Seven learned and eight offer successes finished too late for credit. For this workload a short request might benefit from the simpler order or a cached model. The latter was not tested.

## What was timed

Each trial starts with the same task IDs and fixed material partition as [learn-cost](../learn-cost/). The driver loads the records and assigns folds before timing. It clears the corresponding feature values and computes features afresh in the timed section. The five folds cover 3,543 branching Black-to-move tasks from 1.c4. Every fitted tree uses only replayed successes outside its test fold. The offer heuristic favors a move that sacrifices a piece and then fewer legal replies. Both break ties by ID.

* The monotonic clock starts before timed feature extraction. The learned arm fits the same 64 depth-two regression trees from scratch. The offer arm computes features only for its test fold. Both clocks include scoring, sorting, process startup, search, move-stream I/O and verification.
* Each dispatched job launches a fresh native solver with 100,000 slots and a fixed move order for that trial. No pool or table probe supplies a solution. A separate array-board implementation in the driver checks the strategy from its FEN. Only a complete replay by 2,500,000 microseconds earns credit. The driver lets a final job finish and excludes any late result. It never converts missing or late proofs into losses.
* The ledger records completion just after replay. Copying a credited stream to the audit archive and logging a job consume time before another dispatch. The last log flush, compilation, loading the common dataset and the original cost-label searches are outside the budget.
* We alternated arm order by fold and seed on a GB10 at low CPU priority with other workloads active. This was a single paired run per fold and move order. Seed 89 was also used in the earlier slot test. The other seeds change search order, not the train/test families. The results measure discovery of cheap leaf strategies. Repeated roots are not independent samples, and no whole opening was timed.

## Reproduce

From the repository root with Linux, Bash, gzip and a C++23 compiler (tested with GCC 13.3 on ARM64), use the archived [jobs](jobs.csv), [trials](trials.csv) and [choice streams](wins.txt.gz). The independent audit recalculates counts from recorded timestamps and replays every credited strategy. It cannot independently attest wall-clock measurements.

```bash
set -euo pipefail
p=bench/learn-time
w=$(mktemp -d)
awk -F'\t' '$1=="mustwin"&&!seen[$2]++{print ++n,$2}' \
  proving-c4/rc1/{e5/ba4,h5/rc8,h4}/frontier.tsv >"$w/tasks"
c++ -O3 -std=c++23 "$p/audit.cpp" -o "$w/audit"
gzip -dc "$p/wins.txt.gz" | "$w/audit" "$w/tasks" "$p/trials.csv" "$p/jobs.csv"
```

For new measurements, run the following. A wall-time budget naturally gives different counts across runs.

```bash
nice -n 19 "$p/run.sh" "$w/new"
gzip -dc "$w/new/wins.txt.gz" | "$w/audit" "$w/new/tasks" "$w/new/trials.csv" "$w/new/jobs.csv"
```
