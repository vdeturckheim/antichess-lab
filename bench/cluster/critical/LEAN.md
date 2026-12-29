# Live RDMA queue for the 1.c4 Kd8 branch

Each rank logged one success in its last twelve completed attempts with the snapshot queue. Some ranks failed before selection while other ranks timed out waiting for peers. The old script needed a stable copy of four mutable graph files totalling approximately 12–23 GB per rank. The logs do not isolate every failure.

[lean-pull.sh](lean-pull.sh) ranks registered open positions from the live status and todo files. It retries a failed read and falls back to one seed so a rank with no picks can still process work for its peers. These files guide scheduling only. The selector reserves up to 96 of 384 picks for partial sibling groups. The pool deduplicates by full FEN and dispatches batches of 192. Each rank replays returned certificates from the opening after local remapping, then stages only passing files via hard links. The resident graph handles propagation. The queue never writes the shared journal.

This changes the sampled population. The original queue expanded unregistered children. The replacement revisits registered positions at higher effort. Memory and disk guards can still skip a rank, and the transport still requires all four ranks.

## Four-machine pilot

[Raw output](lean.csv) follows the column order in [pool.cpp](../pool.cpp). Times include search and coordinator verification. They exclude ranking, distribution of the merged response, opening replay and graph refresh. Each of the first three rounds reused exactly the same [1,512 tasks](lean-tasks.tsv.gz) in the same order. The last used fresh picks.

| GPU budget | Positions | Pool seconds | Wins | Losses | Certificates/s |
|---:|---:|---:|---:|---:|---:|
| 1M | 1512 | 2.53235 | 1 | 0 | 0.395 |
| 4M | 1512 | 6.38678 | 3 | 1 | 0.626 |
| 10M | 1512 | 25.6874 | 6 | 2 | 0.311 |
| 4M | 1514 | 4.89573 | 5 | 0 | 1.021 |

The 4M setting had the highest observed yield on the fixed batch. Hardware was shared with ongoing searches. Order, cache warmth and workload contention were uncontrolled. One sweep cannot establish an optimum or predict time to an opening proof.

Across the four rounds, 13 distinct paths passed independent replay and matched live graph signs. Two mover losses had winning parents in the graph. [Certificates](lean-results.tsv.gz) contain 29,664 replay nodes in total, including any shared subtrees counted repeatedly. These are local results. The opening remains unresolved.

## Recheck on Linux

```sh
set -eo pipefail
d=bench/cluster/critical
bash "$d/test-lean-pull.sh"
g++ -std=c++20 -O3 -I. "$d/audit-gains.cpp" -o /tmp/audit-queue
gzip -dc "$d/lean-results.tsv.gz" | /tmp/audit-queue 13
gzip -dc "$d/lean-tasks.tsv.gz" | sha256sum
```

Expected uncompressed task SHA-256 is `20956478d986879599f0487f69086fa81596cd68302dd093a48de68374b29326`. The regression test mocks the transport and exercises mixed valid and invalid results, fallback and repeat delivery with the real opening verifier.

For an existing four-rank Kd8 lane, install the verifier as `pull/audit-gains` alongside rank48, pool, lift.base and the updated run-pull.sh. Use the lane's existing HOSTS, LEAF_INDEX and LEAF_SHARDS environment. Run the following in each pull directory with a common start and end epoch, and rank 0–3. Stop the snapshot loop via its STOP file. The new loop checks STOP.lean between rounds.

```sh
QUEUE_BUDGET=4000000 bash lean-pull.sh "$rank" "$start" "$end" >>lean.log 2>&1
```

For fixed-input trials, use an isolated copy of the queue, replace the selector loop with a copy of the saved local batch and vary QUEUE_BUDGET. To reconstruct the same ordered aggregate from the archive, split its decompressed rows into consecutive chunks of 378 and supply one per rank in order. Live graph state and the leaf cache are external inputs.
