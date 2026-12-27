# Which CUDA retries advance the proof?

The four workers repeatedly visit a deep-search path under the same policy and budget. Since wave 180 through the initial audit, 21,204 such retries returned zero certificates. The count uses an identical path in an earlier unresolved focus job with the same wave number modulo four. We checked the recorded modes and budgets against the fixed four-wave rotation. This observation is specific to this campaign. It does not imply that a repeat cannot succeed.

| Worker | Deep attempts | Same-policy retries | Fraction of expansions on those retries |
|---|---:|---:|---:|
| A | 15180 | 4614 | 34.0% |
| B | 27060 | 6364 | 25.9% |
| C | 22770 | 7057 | 34.1% |
| D | 14190 | 3169 | 25.1% |

## Candidate selection

The [selector](../rank.cpp) first computes the original list. It only replaces previously unresolved attempts from the same policy and budget. It keeps the path prefix, avoids duplicate FENs and preserves the original pick when there is no substitution available. Candidates must have previous estimates and must be absent from the extra-batch attempt log. Reuse the history only with fixed settings and the same path namespace. Every proof still needs replay.

Simply taking the next candidate in rank order produced 42 checked results versus 40 for the original lists over four 204-root batches. The **balanced** policy instead favors small proof or disproof estimates, shorter paths and fewer visits. Here are complete batch results, including unchanged selections. Each cell gives checked results and milliseconds from search launch through staged replay. Ranking time is excluded.

| Worker | 4M wave | Original | Balanced | Fresh 7M wave | Original | Balanced |
|---|---:|---:|---:|---:|---:|---:|
| A | 229 | 10 / 5183 | 24 / 12473 | 230 | 13 / 7381 | 23 / 14303 |
| B | 265 | 14 / 11328 | 18 / 7767 | 266 | 17 / 8467 | 22 / 13728 |
| C | 253 | 9 / 6617 | 30 / 11286 | 254 | 12 / 13209 | 28 / 13037 |
| D | 225 | 7 / 7662 | 13 / 11059 | 226 | 15 / 12850 | 17 / 10942 |

Balanced ran after the original tests on the first snapshots and used an updated spare exclusion list. On fresh snapshots we alternated order across workers and used 116 roots each. In that second test balanced returned 90 results in 52.010 worker-seconds versus 57 in 41.907, about 27% more per second. Concurrent production activity affected timings. This is a small experiment on selected local positions.

## Measuring immediate parents

A loss for the mover at a child proves a win at the parent if the combined strategy replays. We increased the penalty for predicted mover wins from 0.6 to 2.0 in **parent** mode. **White** adds another 1.4 penalty unless the prediction is a loss for Black. These scores only affect ordering.

We compared replacement slots from full 330-root lists. To control for device variation, we searched each pair's union once, then reconstructed each policy's local graph separately from its own child proofs and previously open immediate parents. The count below requires a winning joined parent with a replayed certificate. It does not measure elapsed time or subsequent propagation to the root.

| Worker | 4M wave | Slots | Balanced parents (White) | Parent mode (White) | 7M wave | Slots | Parent mode (White) | White mode (White) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| A | 233 | 107 | 3 (2) | 10 (3) | 234 | 70 | 5 (2) | 3 (3) |
| B | 269 | 105 | 1 (0) | 10 (1) | 270 | 51 | 6 (1) | 1 (1) |
| C | 257 | 88 | 4 (2) | 10 (4) | 258 | 64 | 11 (8) | 10 (10) |
| D | 229 | 98 | 2 (1) | 6 (3) | 230 | 111 | 11 (8) | 8 (8) |

At 4M, parent mode produced 36 immediate parent wins versus 10 for balanced, despite solving only 37 child positions against 70. At 7M, White mode found 22 White wins versus 19, but lost all 14 Black wins. We deployed parent mode because either side's win can settle a proof obligation or refute an unproductive strategy.

## Replay and repeat

The [archive](wins.tsv.gz) contains 53 distinct local FENs from 101 parent certificates across both experiments. We kept the smallest observed tree per FEN. Each row stores node count, local path key, FEN and JSON. There are 25 White wins and 28 Black wins. These are local results. We have not established novelty or a forced result for 1.c4. Paths have different worker seeds and cannot be replayed from the initial position without their approaches.

From the repository root on Linux run

```bash
p=bench/c4gpu/early
bash "$p/test-retry.sh"
bash "$p/retries/check.sh"
g++ -std=c++20 -O3 -mcpu=native -ffp-contract=off "$p/rank.cpp" -o "$WORKER/rank.policy"
install -m755 "$p/retry-rank.sh" "$WORKER/rank.native"
```

The last two commands require WORKER to point to a configured [native ranking worker](../RANK.md). Create retry.stop there to revert to the original ordering. On a stopped GB10 worker with its own estimates, frontier, journal history and compiled binaries, invoke [compare.sh](compare.sh) from the worker directory with the next wave and a new output directory. Use waves congruent to 1 or 2 modulo four for the two experiments. The exact live snapshots are transient. A rerun of the worker D 4M comparison reproduced both parent counts.
