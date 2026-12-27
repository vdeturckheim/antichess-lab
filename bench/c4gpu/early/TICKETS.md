# Faster CUDA proof propagation on forced lines

The [CUDA ticket search](../../../src/gpu.cu) assigns an interval of lanes to each selected node. In antichess a compulsory capture often leaves only one legal move. Even with several legal moves, the search sometimes assigns the entire interval to one child. We tested two ways to reduce work in these cases.

1. The first variant skips lane division when one child gets all the work. It retains the first minimum-cost index during selection so it can skip rescanning earlier moves. When there is only one legal move it bypasses the pending counter.
2. The final variant marks any edge with one selected child in the high bit of the lane-local path index. Only one lane can return through such an edge after completing the child, so that lane updates the parent directly. Real forks still wait for the final child using the original atomic countdown. The tag is disabled for shared caches and arenas with an exclusive upper bound above 2³¹. Those paths use plain indices and the countdown.

The opt-in FAST_TICKETS switch leaves the original implementation available. It changes neither antichess move legality nor the per-root search budget. Search estimates and the order of concurrent allocations may still vary near the budget limit.

## Timings

Each comparison ran four searches per GB10 worker, using a saved local deep frontier. Runs alternated ABBA and BAAB between workers. The controller serialized these tests with its normal GPU batches. Other system activity could continue. See the [48 raw measurements](tickets.csv) for order, counts and timings. The search column is the executable's timed search including its internal checks. The elapsed column also includes process startup, file handling and replay by a separate CPU executable.

| Trial in CSV | Variant A | Variant B | Elapsed A / B (s) | Verified A / B |
|---|---|---|---:|---:|
| first.log | Rebuilt original | First variant | 61.560 / 54.437 | 74 / 75 |
| second.log | First variant | Final variant | 54.059 / 49.985 | 75 / 75 |
| ticket.log | Installed production executable | Final variant | 47.756 / 39.689 | 78 / 78 |

The final comparison took **16.9% less time through independent replay**, equivalent to 20.3% higher throughput in this sample. Within each worker all four final outcome lists and replayed certificate journals matched byte for byte. Counts include repeated runs. They do not count unique discoveries or establish a speedup for the opening as a whole.

The first two trials each had a one-position coverage variation on worker D under bands128. The runs returned either nine or ten proofs from 204 candidates, with no opposing verdicts. An unresolved result remains unknown. The last trial used different positions and compared against the installed binary because its digest differed from the rebuilt control.

| Worker | First and second wave / mode | Final wave / mode |
|---|---|---|
| A | 211 material128 | 273 bands128 |
| B | 250 counter128 | 306 counter128 |
| C | 232 negamax128 | 296 negamax128 |
| D | 205 bands128 | 275 material128 |

Root counts and budgets were 52 × 15M for material128, 116 × 7M for counter128, 80 × 10M for negamax128 and 204 × 4M for bands128. The order in the final trial was ABBA on workers A and C, BAAB on B and D.

## Reproduction

Use an idle GB10, CUDA with sm_121 support, a C++20 compiler and a saved adaptive worker's deep task file. The historical task files and production executable are not distributed. From the repository root, build both variants in a fresh staging directory with the existing [build script](build.sh). The first variant is also available at commit 174ba53.

```bash
set -euo pipefail
p=bench/c4gpu/early
mkdir -p build
d=$(mktemp -d "$PWD/build/tickets.XXXXXX")
cp "$p"/{build.sh,lift.cpp,journal.hpp,bench-tickets.sh} "$d/"
bash "$d/build.sh"
mv "$d/search" "$d/ticket-A"
NVCC_PREPEND_FLAGS=-DFAST_TICKETS bash "$d/build.sh"
mv "$d/search" "$d/ticket-B"
mv "$d/lift" "$d/lift.base"
cd "$d"
bash bench-tickets.sh /path/to/deep bands128 4000000 204 ABBA
```

The [harness](bench-tickets.sh) stops if replay fails or any two solved verdicts conflict. It reports coverage and journal differences separately. Production uses the final binary on all four workers.
