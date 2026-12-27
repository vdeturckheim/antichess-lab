# Selecting the next 1.c4 search positions

During a refresh the worker chooses 2,400 new scouting positions and 330 unresolved positions for deeper search. The [original scheduler](schedule.awk) scores candidates, sorts all rows by weight, numbers them within each path prefix and sorts again by that number and weight. The [C++ implementation](rank.cpp) keeps at most the requested number of candidates per prefix. Any discarded row already has at least that many better rows from its own prefix ahead of it. It therefore cannot enter the final selection. A partial sort merges the retained rows in the original order.

The implementation preserves the first occurrence of a FEN, the full quiet-move clock, the sign of the mover's score and the three scheduling policies. It reads the same fixed GNU awk random sequence from a local file so sampling does not change between schedulers. The comparison assumes the worker's canonical single-space FEN formatting and C locale. The selector reads search estimates only. It never supplies a proof or a terminal value.

## Measured cost

Across 24 comparisons on four live GB10 workers the old pipeline took 152.297 seconds and the native selector took 22.342 seconds. The two ranking operations together saved a mean of 10.83 seconds per worker round. The 6.82× ratio applies only to ranking. The original pipeline ran first on each frozen snapshot with concurrent production load, so cache and load variation can affect these figures. One-time compilation and random sequence generation are excluded.

All 24 output lists matched byte for byte, including order. Each worker used width 17 and three turn values to exercise all policy branches. Inputs were copied to tmpfs. The data sets are transient and the full snapshots are not distributed.

| Worker | Scouting rows | Deep rows | Estimate rows |
|---|---:|---:|---:|
| A | 2,658,279 | 195,307 | 595,140 |
| B | 4,360,473 | 282,567 | 688,012 |
| C | 2,805,353 | 188,384 | 657,930 |
| D | 3,507,855 | 252,636 | 577,740 |

Wall time in milliseconds for each invocation follows.

| Worker | Turn | Scout original | Scout native | Deep original | Deep native |
|---|---:|---:|---:|---:|---:|
| A | 213 | 11585 | 1433 | 1517 | 284 |
| A | 214 | 11617 | 1704 | 1298 | 444 |
| A | 215 | 8736 | 1414 | 1238 | 315 |
| B | 213 | 18262 | 2254 | 1826 | 374 |
| B | 214 | 16417 | 2064 | 2043 | 417 |
| B | 215 | 18814 | 2175 | 2057 | 396 |
| C | 213 | 7308 | 1495 | 1050 | 190 |
| C | 214 | 7825 | 1253 | 932 | 206 |
| C | 215 | 7314 | 1345 | 829 | 209 |
| D | 213 | 9538 | 1332 | 1173 | 249 |
| D | 214 | 9095 | 1218 | 1152 | 184 |
| D | 215 | 9611 | 1128 | 1060 | 259 |

## Reproduce

Use Linux, GCC with C++20, GNU awk and GNU sort. From the repository root, run the synthetic comparison, then optionally pass a frozen directory containing estimates, children.tsv and todo.tsv. The test also truncates its private random sequence and checks fallback output.

```bash
p=bench/c4gpu/early
bash "$p/test-rank.sh"
TMPDIR=/dev/shm bash "$p/test-rank.sh" /path/to/frozen-directory
```

For deployment, point WORKER at an adaptive worker with the updated driver. Generate the sequence with the same awk version the worker uses. The benchmarks used GNU awk 5.2.1.

```bash
g++ -std=c++20 -O3 -mcpu=native -ffp-contract=off "$p/rank.cpp" -o "$WORKER/rank.new"
LC_ALL=C awk 'BEGIN{for(i=0;i<10000000;i++)printf "%.17g\n",rand()}' >"$WORKER/jitter.next"
mv "$WORKER/jitter.next" "$WORKER/rank.jitter"
mv "$WORKER/rank.new" "$WORKER/rank.native"
```

The driver uses the original pipeline when rank.stop exists, when the binary or sequence is unavailable, or when native ranking fails. If the sequence runs out, regenerate it with a larger count. The temporary output file prevents a partial native selection from mixing with fallback rows.
