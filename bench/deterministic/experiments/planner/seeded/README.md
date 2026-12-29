# Does probing a strategy pool inside DFPN help?

**Direct replay explained all 47 extra successes on the 236 recovered histories.** Once we removed the 48 histories already solvable by grafting, both configurations proved the same two of 188. On a separate public split both configurations also returned the same 363 of 422. These trials support looking for an existing certificate before allocating search. They do not establish that deeper probes are useless in other search regimes.

## Matched experiment

[build.sh](build.sh) generates the relative-weighted variant of Compact in a new directory. A patch in the generated source selects the proper pool header and assigns proof numbers relative to the winning color. Each pass consults only the winning strategies for its target color. Both arms run that same executable. The baseline leaves the pool unmapped.

[import.sh](import.sh) checks the source trees from the initial position, then separates White and Black wins using both the side to move and the signed result. A read-only local table per color indexes nonterminal subtrees by the full bitboard state, including en passant. History and clock are absent from that key. A hit offers a candidate tree. A resulting certificate must pass full-history replay, including repetitions and the quiet-move limit. [run.sh](run.sh) also runs the d6 audit. Both replay entry points share the square-board rules. The number of imports can include many visits to the same position.

The first pass targets the mover, the second targets the opponent if needed. Both use DFPN profile 14, scale 6, slack 0, cutoff 96, an 18-bit search cache and the bishop filter disabled. Four low-priority CPU workers on one Linux GB10 ran pairs with alternating arm order. Seconds below sum elapsed time per job through the first independent replay. They include process starts and per-pass mapping. They exclude pool construction, the preliminary graft check and final batch audits. Jobs overlap, and other research was active. These are single observations.

| Cohort | Slots per color | Matched successes | Plain expansions | Pool expansions | Imports | Plain s | Pool s |
|---|---:|---:|---:|---:|---:|---:|---:|
| Recovered, direct hits removed | 262,144 | 2/188 | 96,807,355 | 96,269,692 | 125,849 | 12.74 | 15.71 |
| Same 188 | 2,097,152 | 2/188 | 764,938,010 | 763,207,036 | 790,390 | 84.78 | 101.57 |
| First 48 planner rows | 262,144 | 0/48 | 24,995,701 | 24,984,215 | 12,696 | 3.45 | 4.01 |
| Bishop probe | 262,144 | 1/23 | 11,204,231 | 11,179,716 | 12,108 | 1.00 | 1.24 |
| Public split | 65,536 | 363/422 | 9,276,243 | 9,276,088 | 22 | 4.41 | 4.66 |

The recovered pool used 21 address bits per color and 5,544 input trees (3,894 Black and 1,650 White). Across all 236 histories the baseline found three wins and the seeded search found 50. Among 48 already covered histories the baseline found one and the seeded search recovered all 48. The [raw paired jobs](results/paired.csv.gz) use a direct flag for those histories. Cohorts overlap. The [51 distinct witness trees](results/witnesses.tsv.gz) include the direct recoveries. The larger input book is private. Its [digest](results/source.sha256) and the [direct matches digest](results/direct.sha256) identify those original inputs and outputs.

## Reproduce with public data

The [public split](split.sh) uses 326 trees from the [first tactics book](../tactics/) with 18 address bits per color. Of the 438 later histories in the extension and closed files, 16 already have graftable proofs. The [paired measurements](results/split.csv.gz) cover the other 422. Later certificates supply comparison signs only.

A [positive control](control.sh) removes the first move from 36 known wins, imports just the resulting losing children and attempts to reconstruct the parents. No direct graft matched. At 256 slots per color the baseline solved none. Imports recovered [25 parents](results/control.csv.gz), including four White and 21 Black wins. This deliberately gives the solver a proof one move away. The script also checks that a Black pool supplied for a White pass is rejected.

Run on Linux with GNU awk, Bash, GNU coreutils and GCC supporting C++23.

```bash
set -euo pipefail
p=$PWD/bench/deterministic/experiments/planner/seeded
w=$(mktemp -d)
b=$w/bin
bash bench/deterministic/build.sh "$b"
bash "$p/build.sh" "$w/tools"
bash "$p/verify.sh" "$b" "$w/tools"
bash "$p/control.sh" "$b" "$w/tools" "$w/control"
bash "$p/split.sh" "$b" "$w/tools" "$w/split"
```

[verify.sh](verify.sh) replays the published checkpoint witnesses and checks the signs against both arms. For a retained private snapshot [cohort.sh](cohort.sh) expects a directory with roots, plan and base.tsv plus the bishop probe positions. [collect.sh](collect.sh) packages the results from inside that completed work directory. Pool files are machine-local disposable artifacts. All unresolved keys stay unknown.
