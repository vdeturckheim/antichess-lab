# Filling unused Kd8 queue slots

The live queue is capped at 384 positions per rank. The original selector skips parents with one legal move. For such a parent either sign of its child determines the opposite sign of the parent. The new selector picks the ends of forced runs. WIDE_EXIT adds a preference for short paths and high mobility after the forced sequence. The mixed wrapper preserves the original picks and only uses remaining capacity. Neither score establishes an outcome.

## Four-rank pilot

Each row used the same 4M material128 budget on a changing live frontier with a shared trial history. [Pool metrics](backfill.csv) are in trial order. A parent counts only if a single child witness wrapped with the final move passed opening replay, counting a given path once. This conservative test misses closures requiring sibling proofs. Pool seconds include coordinator verification and exclude ranking, separate parent replay and live graph ingestion.

| Selection | Distinct tasks | Child proofs | Direct parents | Pool seconds |
|---|---:|---:|---:|---:|
| Original | 687 | 9 | 0 | 3.186 |
| Forced | 1520 | 1 | 1 | 5.529 |
| Two captures | 1517 | 10 | 0 | 3.416 |
| Forced | 1477 | 1 | 1 | 5.731 |
| Forced, wide exit | 1507 | 1 | 1 | 4.236 |
| Forced, wide exit | 1535 | 3 | 3 | 4.848 |
| Mixed | 1536 | 11 | 1 | 6.943 |

The forced runs yielded 2/11.26 and 4/9.08 direct parents per pool second respectively. The mixed trial produced two witnesses for one parent. This sample is too small to infer a sustained speedup. No opening was solved. The trials used disjoint picks within their own history, while ordinary workers kept searching concurrently.

## Reproduce the checks

From the repository root on Linux, in a scratch checkout with a configured [lean queue](../LEAN.md), build the two selectors and verify the six [forced parent certificates](forced-up.tsv.gz).

```sh
set -eo pipefail
d=bench/cluster/critical/priority48
g++ -O3 -std=c++20 -I. "$d/rank.cpp" -o rank48.base
g++ -O3 -std=c++20 -I. -DFORCE_PARENTS "$d/rank.cpp" -o forced-rank
g++ -O3 -std=c++20 -I. "$d/../audit-gains.cpp" -o audit-gains
gzip -dc "$d/forced-up.tsv.gz" | ./audit-gains 6
install -m 755 "$d/backfill.sh" rank48
```

Keep all three selector files together in the private pull directory. Run the regular lean queue. For isolated trials substitute either binary directly, optionally set WIDE_EXIT=1 for the forced selector, or build rank.cpp with -DDOUBLE_CAPTURE for the two-capture control. The control samples positions with two legal moves where the first lands on an occupied square. En passant can be missed by that sampling heuristic. The legal generator and verifier remain unchanged.
