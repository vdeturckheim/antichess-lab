# Rescuing partial sibling groups in the tactical queue

A verified loss for a child’s side to move is sufficient to certify its parent as a win. The tactical mode in [close.cpp](../close.cpp) requires every open sibling to appear in the unregistered child list. Once one unresolved sibling has been registered, that rule can hide useful refutations. Also, [pull.sh](../pull.sh) caps the list before removing paths previously sent to workers.

This isolated selector keeps the complete-group tactical score. It skips tried paths before the final cap and deduplicates the output by exact FEN. Up to 48 of 384 slots go first to partial groups, one per parent. Their score uses the cascade depth for a hypothetical mover loss and the usual forced captures, material and path length. The wide-group filter uses the total number of open siblings. Forced-capture counts retain the incumbent occupied-destination heuristic, which misses en passant. The move generator still plays it legally.

## Reproduce from the repository root

```sh
bash bench/cluster/critical/priority48/test.sh
g++ -std=c++20 -O3 -I. bench/cluster/critical/priority48/rank.cpp -o /tmp/rank48
/tmp/rank48 private/latest.tsv private/children.tsv ../tried 384 48 >local
```

The last line illustrates the replacement for both selection lines inside a private pull round. Use a consistent snapshot and a newline-terminated history containing one path per line. Use an empty history file for a fresh run. The final arguments are the batch cap and partial-group cap. A nonempty short batch succeeds. An empty selection returns 4. Keep the pool, exact-FEN remapping, isolated lift and certificate replay unchanged. This experiment does not modify any live script.

## Frozen test on one Linux ARM CPU

* The two-rook fixture with one registered sibling produces no incumbent pick. The reserve selects the remaining move and the independent checker accepts the resulting three-node parent win.
* On 2,393 unique FENs from [unseen.tsv.gz](../unseen.tsv.gz) with no registered children, the first 384 rows match the incumbent byte for byte. Marking those paths as tried yields another 384 disjoint picks.
* The test then registers the first generated move per root as unresolved and restricts selection to the 42,405 remaining immediate edges. The incumbent emits zero rows by construction. The reserve selects 48 distinct FENs from distinct parents. Reversing the input edges gives identical output.
* Only after selection does the test extract matching single-move witnesses from [unseen-proofs.tsv.gz](../unseen-proofs.tsv.gz). Nine child certificates pass cold lift. All nine reconstructed parent wins pass standalone replay. Other picks remain unlabelled.

These are archived wins on an artificial frontier. The experiment establishes coverage, with no new 1.c4 result or measured speedup.

## Matched live frontier snapshots

[Measurements](mixed.csv) from four active Kd8 workers compare two allocations after filtering tried paths. Each rank copied its positions, history, child list and certificates. A and D ran reserve zero first. B and C reversed that order. Each arm selected 384 tasks per rank, material128 with one million slots each and device transpositions enabled. Times sum the four workers from ranking through CPU lift. Snapshot copying and the later full-history audit are excluded.

| Reserved | Worker seconds | Verified children | Previously open parents |
|---|---:|---:|---:|
| 0 | 62.06 | 631 | 6 |
| 48 | 59.80 | 660 | 6 |

The six parent paths matched exactly. The extra 29 child results did not add any parent closures. This single pair on busy workers cannot establish a timing advantage. The live queue now filters history before capping the list and keeps the reserve at zero. Both policies tested here use the same improved history handling.

The six Black wins cover paths below 12.Kd1, 12.e3 and 12.Kd3. None resolves those moves. The full-history audit checked 15,200 strategy nodes including any overlaps. The live workers accepted all six. To audit the archived results from the repository root, run

```bash
set -eo pipefail
d=bench/cluster/critical
mkdir -p build
g++ -O3 -std=c++20 -I. "$d/audit-gains.cpp" -o build/audit-mixed
gzip -dc "$d"/priority48/{A,C,D}.tsv.gz | build/audit-mixed 6
```

To rerun the protocol on a new private frontier, compile rank.cpp as pull/rank48 in a [resident worker](../SERVICE.md) with leaf paths configured. Run `bash /path/to/paired.sh A fresh-directory` from the lane on worker A, substituting the matching letter on each worker. The original large snapshots are private.

## First recovered distributed round

One worker had copied an empty task file during a rewrite. The other ranks could not finish that exchange. The exchange now retries changing or empty task snapshots, and both distributed jobs wait briefly for memory headroom. All four ranks completed both jobs on the next run. With 384 local proposals per rank, the coordinator reported 617 mover wins and one mover loss. The Bc3 lane assembled [five additional path certificates](pool.tsv.gz), one Black win and four White wins. Four paths reach the same board layout with differing clock or en passant fields. Do not count those as independent opening defenses. Run `gzip -dc bench/cluster/critical/priority48/pool.tsv.gz | build/audit-mixed 5` to replay them.
