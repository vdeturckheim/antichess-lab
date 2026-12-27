# Reusing internal antichess strategies

A complete proof can contain an answer to another open position several moves below its root. The [harvester](../harvest.cpp) indexes targets by piece placement, side to move and en passant square. A match is only a candidate. It replays the complete strategy at the destination halfmove clock, checks the entire source and emits nothing until the whole journal passes. The [test](../test-harvest.sh) includes a valid compulsory capture at clock 98, a rejected live position at clock 99, a side mismatch, a nested proof and an invalid later source. A matching local position alone never certifies its approach history. The normal graph builder replays joins with repetition and clock checks.

## One pass on four workers

Each GB10 scanned its own journal on CPU while production searches continued. Times include indexing and replay through output, excluding the subsequent graph rebuild. Nested-only entries had no successful source-root match. The sampled todo files omitted some registered paths and included paths with no matching registration, which were skipped. Copies were taken during live jobs, so some targets already had answers by the time of the comparison.

| Worker | Journal rows | Replayed nodes | Seconds | Root matches | Nested only | Newly settled paths | Of which joined | Live imports |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| A | 342993 | 48428644 | 25.35 | 1057 | 261 | 1404 | 86 | 1290 |
| B | 334480 | 35974314 | 18.93 | 781 | 159 | 1018 | 78 | 926 |
| C | 410111 | 55672855 | 36.93 | 1485 | 243 | 1805 | 77 | 1703 |
| D | 281704 | 22584246 | 15.72 | 648 | 107 | 753 | 40 | 702 |

All 4,741 output trees passed a second replay. A frozen before/after comparison using the same all.tsv, seed and journal with only the harvested entries added settled 4,980 previously unresolved paths. This comprised 4,699 direct and 281 joined results. The active frontier fell by 14,122 paths in total, including descendants no longer needed. That reduction does not mean every removed descendant was solved.

On the live workers we staged 4,621 still-open paths without overwriting pending certificates. All were resolved at the subsequent status check. Other ongoing jobs can contribute to those outcomes. These are path counts, not globally distinct boards or a percentage of 1.c4 solved. The pass was a one-time experiment. It does not establish a sustained rate.

## Repeat

Use a frozen worker copy containing all.tsv, todo.tsv, seed and trees/certificates.tsv. Work in a private directory, with no concurrent writes. The exact transient inputs are not distributed. Run from the repository root with SNAP set to that directory.

```bash
set -euo pipefail
p=bench/c4gpu/early
bash "$p/test-harvest.sh"
bash "$p/harvest/check.sh"
t=$(mktemp -d)
g++ -O3 -mcpu=native -std=c++20 -I. "$p/harvest.cpp" -o "$t/harvest"
g++ -O3 -std=c++20 -I. "$p/lift.cpp" -o "$t/lift"
mkdir "$t/trees"
cp "$SNAP/trees/certificates.tsv" "$t/trees/"
"$t/harvest" "$SNAP/all.tsv" "$SNAP/todo.tsv" "$t/trees/certificates.tsv" >"$t/new.tsv"
"$t/lift" "$t/trees" "$t/out" "$SNAP/seed" <"$SNAP/all.tsv"
cp "$t/out/status.tsv" "$t/before"
cat "$t/new.tsv" >>"$t/trees/certificates.tsv"
"$t/lift" "$t/trees" "$t/out" "$SNAP/seed" <"$SNAP/all.tsv"
awk -F '\t' 'FILENAME==ARGV[1]{if(!$2)a[$1];next}($1 in a)&&$2{n++;j+=$6~/json$/}END{print n,j}' "$t/before" "$t/out/status.tsv"
```

The [standalone replay script](check.sh) contains the FENs for four example joined White wins, one from each worker. Each is a local result with no novelty claim.
