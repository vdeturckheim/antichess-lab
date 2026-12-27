# Batching deep searches after 1.c4

Each root has its own CUDA block, node arena and proof budget. Increasing the number of independent roots in one launch gives the device more blocks to run and removes three process launches in each comparison. We did not isolate the contributions of occupancy, startup time or variation in root difficulty.

## Results

Across eight paired runs the original configuration took 271.743 worker-seconds for 76 replayed results. The wider launches took 104.509 worker-seconds for 75. That is 2.57 times as many replayed results per second in this sample. These totals count repetitions. This experiment measured the deep stage only. Neither the sample size nor the workload establishes an opening-level speedup.

A is four consecutive launches and B is one launch on their concatenated inputs. Each worker repeated the same positions with the order reversed. Times are wall-clock milliseconds from the first search process through standalone CPU replay of the returned proofs. The search-only columns exclude that final replay. All four GB10 machines were also running production searches, so contention varied. Each mode used one worker and one saved frontier. Avoid comparing modes across rows.

| Mode | Wave | Budget per root | Roots A → B | Order | A search | A through replay | B search | B through replay | Proofs A / B |
|---|---:|---:|---|---|---:|---:|---:|---:|---:|
| material128 | 211 | 15M | 4 × 13 → 52 | AB | 41609 | 41622 | 18425 | 18438 | 3 / 3 |
| material128 | 211 | 15M | 4 × 13 → 52 | BA | 51238 | 51251 | 9494 | 9507 | 3 / 3 |
| counter128 | 250 | 7M | 4 × 29 → 116 | BA | 39905 | 39918 | 17165 | 17176 | 16 / 16 |
| counter128 | 250 | 7M | 4 × 29 → 116 | AB | 39631 | 39643 | 17145 | 17157 | 16 / 16 |
| negamax128 | 232 | 10M | 4 × 20 → 80 | AB | 37899 | 37910 | 14046 | 14053 | 9 / 9 |
| negamax128 | 232 | 10M | 4 × 20 → 80 | BA | 37971 | 37979 | 13882 | 13890 | 9 / 9 |
| bands128 | 205 | 4M | 4 × 51 → 204 | BA | 12086 | 12098 | 5301 | 5312 | 10 / 10 |
| bands128 | 205 | 4M | 4 × 51 → 204 | AB | 11315 | 11322 | 8962 | 8976 | 10 / 9 |

All returned certificates passed replay. Seven pairs had identical outcome lists and certificate journals. In the final pair the outcome lists first differed at row 185. The original comparison stopped at the first mismatch and did not retain the two score vectors. We cannot infer the specific missing result from the counts alone. The current harness prints differing coverage and flags contradictory results before comparing journals. An unresolved search never counts as a draw.

### A regression position

The production journal already contained a [518-node White win](boundary.json.gz) for row 185. This gives a reproducible correctness check, independent of whether a budget-limited run finds that proof. Replay from the repository root using the exact local FEN.

```bash
tmp=$(mktemp -d)
g++ -std=c++20 -O2 tests/replay.cpp -o "$tmp/replay"
gzip -dc bench/c4gpu/early/boundary.json.gz >"$tmp/proof.json"
"$tmp/replay" '5k1r/P5bp/4pp2/2P5/6P1/8/R1K1PP1P/5BNR w - - 0 19' "$tmp/proof.json"
```

The expected output is `win,518`. This local proof makes no claim about an entire opening or an approach history.

## Repeat and deploy

Run [bench-focus.sh](bench-focus.sh) from a GB10 worker with search, lift.base and a saved waves directory. Supply the wave number, mode, node budget and order. The example uses the first 204 rows of an existing deep file. Substitute a local wave. The complete transient task lists are not distributed.

```bash
bash /path/to/bench-focus.sh 205 bands128 4000000 AB
bash /path/to/bench-focus.sh 205 bands128 4000000 BA
```

For [adaptive.sh](adaptive.sh), set FOCUS_SCALE=4 with CAP=205000000 and CHUNK=190 to reproduce the tested widths. This opt-in setting permits up to 820 million node slots when at least 65,000,000 KiB of memory is available. It preserves the per-root budget. A new split falls back to the original size below that threshold. Existing splits keep their original job boundaries after a restart. The separate [scout and overlap settings](OVERLAP.md) remain independent.

### Additional harness check

After adding the score comparison diagnostics, a separate bands128 test on wave 233 of a different worker returned identical outcomes and certificates on 204 inputs. B ran first and took 5,308 ms for search and 5,323 ms through replay. A took 18,503 ms and 18,514 ms respectively. Each found 11 proofs. This single-order follow-up is excluded from the paired summary above.
