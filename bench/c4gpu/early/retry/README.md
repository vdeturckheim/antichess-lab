# Which GPU jobs deserve a second pass?

Small proof numbers (PN) predicted which previously inconclusive positions the GPU could solve on retry. On 24 later waves, selecting the lowest quarter by PN in each wave would have recovered **563 of 812 successes**. The original job order recovered 344. This is a retrospective comparison of completed jobs. It measures coverage of individual roots, with either color allowed to win. An easy win for the wrong side can leave the opening proof unchanged.

## Design and results

The [initial pairs](pairs.gz) match an unsuccessful material128 search to a negamax128 retry of the same path with the same node allocation. We trained a small lookup table on 2,321 attempts under 7.b4. It groups proof and disproof numbers into powers-of-four bins capped at nine, and scores a bin as (hits + 1) / (attempts + 10). We then ranked retries under the h3 transposition. These are related branches of one opening. Positions can recur at different budgets.

Each entry counts successes among the first quarter of jobs, rounded down per group. PN and work sort ascending. Ratio sorts by PN divided by disproof number. Extreme favors either direction by absolute log ratio. Ties retain input order.

| Test | Jobs | All hits | Selected | Input | PN | Ratio | Extreme | Work | Learned |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 300k | 3,706 | 11 | 926 | 0 | 11 | 11 | 11 | 11 | 11 |
| 1M | 3,421 | 32 | 855 | 3 | 29 | 28 | 28 | 7 | 28 |
| Later h3 waves | 7,154 | 812 | 1,778 | 344 | 563 | 497 | 485 | 298 | 480 |

The [later test](late.gz) takes focus jobs in waves 1–24 with a previous inconclusive score in those waves, including same-wave scouts. It uses only the latest prior score and stops tracking a path after a success. Budgets and search modes varied by wave. We compared rankings within each wave. The original scheduler had already selected these candidates. Changing which jobs actually run would change later frontiers. No elapsed speedup or reduction in time to the parent proof follows.

## Reproduce

Run `bash bench/c4gpu/early/retry/check.sh` from the repository root. It rebuilds [the ranking](rank.cpp), compares [initial](metrics.csv) and [later](waves.csv) results at three selection fractions, and independently replays all 892 successful retry records including training. Replay starts at the recorded FEN with its clock. Opening histories are outside this check. Repeated successes need not be distinct positions.

Compressed rows contain arm, budget or wave number, path key, prior PN, prior disproof number, prior expansion count and retry result from the mover's perspective. Zero means unknown. Proof TSVs contain arm, key, FEN and JSON. To extract from the original [sweep layout](../), set B to the b4 directory containing h3 and J to the parent of the c4gpu-b4 and c4gpu-h3 journal directories. Run in a fresh directory with these scripts.

```bash
bash collect.sh "$B" >pairs
bash waves.sh "$B/h3" >late
bash extract.sh "$B" "$J" >proofs.tsv
INPUT=late bash extract.sh "$B" "$J" >late.tsv
```
