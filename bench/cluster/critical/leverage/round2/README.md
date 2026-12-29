# White-targeted probes of the third black move

The earlier [last-reply study](../) examined individual targets that could resolve a seed. This trial instead searched the 116 unresolved Black replies after 1.c4 b5 2.cxb5 d6 and White's third move in four private worker snapshots. A certified White win eliminates one Black choice on that branch. The opening still requires a much larger strategy.

[376 CPU probes](trials.tsv.gz) expanded 9,721,810,542 positions, including retries and repeated subtrees. Seven yielded [certificates](proofs.tsv.gz) that passed independent replay from 1.c4, totaling 689,183 expanded proof nodes. One candidate was rejected before a successful repair and 368 searches returned unknown.

| Third moves | Successful phase | Proof nodes |
|---|---|---:|
| 3.a4 Qd7 | slackLarge | 38,197 |
| 3.b3 Bf5 | base | 46,626 |
| 3.b3 e5 | variants80 | 20,324 |
| 3.b3 g5 | repair | 446,099 |
| 3.Qc2 Ba6 | base | 16,412 |
| 3.Qc2 Na6 | deep | 27,565 |
| 3.f4 f6 | deep2 | 93,960 |

The first pass used material scale 6, a 96-ply search cutoff and 16 million implicit-sibling slots. Later probes varied depth, scale, threshold slack and repacking. We used low proof number relative to the square root of disproof number as one cue for allocating larger searches. These priorities are heuristics. Concurrent work, adaptive retries and search overlap prevent direct speed comparisons.

For 3.a4 Qd7, scale 6 with 240 million expansions was inconclusive. Scale 4 and slack 16 found a proof after 139 million expansions. For 3.b3 e5 a scale 12 probe found a proof after 4.62 million expansions, despite a previous inconclusive scale 6 search of 210 million. For 3.b3 g5 the first tree failed verification. A build enabling [finite subtree shortcuts](../../../../hard-search/shortcut.hpp) removed two repeated placements in the extracted tree before verification. The standalone replay still checked all paths.

## Replay on Linux

```sh
set -eo pipefail
d=bench/cluster/critical/leverage/round2
w=$(mktemp -d)
c++ -std=c++20 -O3 -I. "$d/../../campaign/audit.cpp" -o "$w/audit"
gzip -dc "$d/proofs.tsv.gz" | "$w/audit" >"$w/verified"
test "$(wc -l <"$w/verified")" = 7
c++ -std=c++23 -O3 -march=native bench/hard-search/compact.cpp -o "$w/compact"
bash "$d/retry.sh" "$w/compact" "$w/audit" variants80 xc2c4b7b5c4b5d7d6b2b3e7e5 "$w/trial"
```

Use a separate build with -DHARD_SHORTCUT for the repair phase. Each row contains phase, key, exact FEN, compact slot count, cache bits, material scale, slack, White depth cutoff, repack count and the compact solver's original comma-separated output. Private node labels, paths and database contents are omitted. The solver's elapsed seconds exclude standalone replay and staging.
