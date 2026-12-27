# How many CUDA threads should search one antichess position?

We tested the [fast ticket kernel](TICKETS.md) with 32–512 threads per root on four GB10 machines. Wider blocks can explore more alternatives before the next proof update. They can also spend a fixed budget on branches that a narrower search would already have eliminated.

## Selection

We measured elapsed time through CPU replay, including startup and file handling. Each worker ran widths serially on the same input in [CSV order](lanes.csv). Totals sum worker time. A verified loss for the mover can establish a parent win immediately. A verified win may need other siblings to establish a parent loss. Unknowns contribute to neither count. The nodes column sums replayed proof costs.

Trials 1 and 2 used one chunk per mode. The narrowest width returned 46 results in 52.323 s in trial 1, compared with 36 in 14.827 s at 256. Trial 2's 512 threads returned 22 in 12.411 s compared with 23 in 14.198 s at 256. We advanced 256 as the common wider candidate.

Trial 3 rotated modes across machines and used 330 positions per worker.

| Mode | 128 / 256 seconds | Verified | Mover losses |
|---|---:|---:|---:|
| Material | 41.089 / 28.766 | 30 / 29 | 8 / 8 |
| Bands | 7.555 / 5.735 | 5 / 7 | 0 / 0 |
| Counter | 13.097 / 9.779 | 14 / 10 | 7 / 4 |
| Negamax | 18.615 / 12.695 | 11 / 10 | 1 / 1 |

We chose 256 for material and bands. Counter lost three mover losses in trial 3. Negamax lost mover losses in both short trials. Keeping those two at 128 gives a retrospective estimate of 61 results in 66.213 s against 60 in 80.356 s, with 16 mover losses each. This estimate uses the selection sample.

## Follow-up

Trial 4 compared just the two changed modes on four other waves, reversing run order within each mode. Of 1,320 input rows, 80 had an exact FEN already tested on the same worker. Search started with empty proof stores each time. These are related positions from a running campaign. Small count differences may reflect search scheduling.

| Width | Worker seconds | Verified | Mover losses | Exclusive to width |
|---|---:|---:|---:|---:|
| 128 | 88.644 | 95 | 14 | 10 |
| 256 | 63.461 | 93 | 14 | 8 |

The changed modes returned **36.7% more verified results per worker-second** and used 28.4% less time. Both widths agreed on all 85 shared verdicts. The union covered 103 rows. The two widths deserve consideration as complementary retries on stubborn positions. Coverage at a fixed budget declined slightly. This test cannot predict time to solve 1.c4.

## Reproduction

Use a GB10 with CUDA sm_121 support, GNU tools and a C++20 compiler. The [task files](lanes/) contain path keys and FENs. Run each worker and trial combination in a fresh directory. For instance, from the repository root run

```bash
set -euo pipefail
p=$PWD/bench/c4gpu/early
mkdir -p build
d=$(mktemp -d "$PWD/build/lanes.XXXXXX")
cp "$p"/{build.sh,lift.cpp,journal.hpp} "$d/"
NVCC_PREPEND_FLAGS=-DFAST_TICKETS bash "$d/build.sh"
mv "$d/lift" "$d/lift.base"
cd "$d"
bash "$p/replay-lanes.sh" A 4
```

Each mode uses a fixed budget and chunk size per [the deep harness](bench-deep-lanes.sh). The harness rejects conflicting solved verdicts. For live use, install [the launcher](deep-width.sh) as search beside search.cuda and write the first eligible wave number to deep-width.start. Creating deep-width.stop disables the override. Only focus jobs change. The driver logs its requested mode and the executable CSV records the actual mode.
