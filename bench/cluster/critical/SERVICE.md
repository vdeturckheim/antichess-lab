# Reusing CUDA workers and closing shared parents

The four 1.c4 focus searches now keep a CUDA process alive between launches. Every request starts a new search tree. The service retains the device allocations and the read-only endgame index. The default limit is 480 roots and 480 million combined node slots. After three idle minutes the service exits. A failed request falls back to a fresh process. Use a private directory and trusted clients. The socket accepts local paths and has no network listener.

## Matched worker trials

Using the [2,400 host archive misses](FUSION.md), each arm ran twice on each machine. These trials bypassed the host prefilter. All arms used the same narrow endgame lookup, search budget and CPU replay. Workers A and D ran cold, warm, TT, TT, warm, cold. B and C reversed the roles of cold and TT. The first request to each service includes startup in whichever arm used it first. Other campaigns ran concurrently. See [raw worker measurements](worker.csv).

| Arm | Summed worker seconds through replay | Verified rows across two repetitions |
|---|---:|---:|
| Fresh CUDA processes | 62.02 | 1,988 |
| Persistent service | 39.59 | 1,988 |
| Persistent with device transpositions | 48.85 | 1,995 |

The persistent service used **36% less worker time** than fresh processes, with identical signs. This is a separate comparison from the wider-launch study. Do not multiply the ratios. The device transposition table offers a different trade-off. It shares solved strategies across roots within a launch, checks board equality and clears between launches. The material heuristic now leaves solved cache hits alone. All emitted certificates pass host replay, including histories at reused nodes. The table added seven successes across repetitions on four distinct paths. Its overhead motivated using it only in the supplemental queue. The all_hits column combines table hits with endgame hits. It cannot measure the table alone.

## Distributed queue

[Timings](queue.csv) include coordinator replay. The first four runs used the same 3,050 distinct FENs, 192 roots per batch and one million slots per root. Each returned 779 mover wins and two losses. The fixed assignment averaged 3.09 seconds and the pull queue averaged 2.89. Each rank received four batches under both policies, so these two pairs alone do not demonstrate a load-balancing advantage.

In the first live round each rank proposed 384 paths. The coordinator deduplicated the 1,536 paths into 1,492 full FENs. Faster workers took the next available batch. The four ranks handled 2, 3, 1 and 2 batches respectively. The coordinator checked 669 wins and three losses for the mover. Three previously unresolved parent paths closed on the Bc3 worker. Two are related by a change of move order. The 7.61 seconds cover dispatch through coordinator replay. Local snapshot preparation, returning merged proofs and local parent joins are excluded. The queue shares a service with ongoing search, so request waiting time varies.

## Selecting valuable work

On [four frozen graphs](frontier.csv), selecting 384 unregistered children per worker by hypothetical chain length gave nine verified child results and one parent. Most picks were continuations of a forced move. The ordinary selector at turn 100 returned 772 child results and one parent. Both sets ran in the same distributed queue with FEN deduplication. A separate material128 trial with the same node budget favored forcing captures below branching parents. It returned 691 child results and two parents. This tiny difference is insufficient to replace the main selector. The supplemental queue uses the capture policy and skips previously attempted keys.

The CPU [boundary pass](boundary.cpp) tries to finish open parents directly from the local replay indices. A single losing child proves a win. A loss requires a winning proof for every legal reply. Hash matches only suggest subtrees. Independent replay checks every completed strategy from the actual position and clock. Each attempt stops after 5,000 probes. The depth limit admits up to six additional forced plies. Missing data, cycles and draw risks cannot certify a result.

The depth-three trial returned 957 replayable candidates in 4.4–6.9 seconds per worker. Rebuilding each isolated graph with those records settled 921 previously open registered rows, including six additional joins. Snapshot skew and aliases mean candidate and delta counts differ. Depth four took 10.5–14.9 seconds for 974 candidates. Live workers use depth three. The first live pass returned 1,173 candidates before deduplication against the simultaneous RDMA exchange and in-flight searches. Their incremental impact was not isolated. No bishop defense closed.

## Verify the seven path results

[Proof records](gains.tsv.gz) include the four extra device-table paths and three live parent paths. The checker reconstructs the legal history from the initial board and reports the side-to-move outcome. No private data or CUDA device is required.

```bash
set -eo pipefail
d=bench/cluster/critical
mkdir -p build
g++ -std=c++20 -O3 -I. "$d/audit-gains.cpp" -o build/audit-gains
gzip -dc "$d/gains.tsv.gz" | build/audit-gains
```

## Reproduce the infrastructure

Start with the [worker setup](README.md) on a Linux GB10 with CUDA, Bash, RDMA development headers and C++20. From the repository root run

```bash
set -euo pipefail
p=bench/cluster/critical
b=build/frontier
bash "$p/build-service.sh"
g++ -std=c++20 -O3 -mcpu=native -I. -DCOMPACT_REPLAY_INDEX "$p/boundary.cpp" -o "$b/boundary"
g++ -std=c++20 -O3 -mcpu=native -I. "$p/close.cpp" -o "$b/close"
g++ -std=c++20 -O3 bench/cluster/pool.cpp -pthread -lrdmacm -o "$b/pool"
```

In an isolated worker, keep the former one-shot database executable as cold. Put server and request beside it and install resident.sh as executable search.db. Keep search.sh as gpu, the prefilter as search and the ordinary CUDA engine as plain. Set absolute LEAF_INDEX and LEAF_SHARDS. Use stable snapshots for the service lifetime. To repeat the timing protocol use compare-worker.sh with the worker letter and the matching fusion reference directory containing scout.0/signs and deep.0/signs. Use a new directory with scout and deep inputs, an executable lift and no prior socket. Set FRONTIER_TT=1 only on requests where reuse is desired.

For the live queue use the trusted RDMA network and common Unix epochs described in the [worker setup](README.md). Install boundary beside share.sh, build and exchange. The updated share loop runs every 600 seconds. The active worker archive must use the compact index layout. In each worker's pull subdirectory place pool, close, run-pull.sh and lift.base. Start the main worker first, then run `bash pull.sh RANK START END` with HOSTS, LEAF_INDEX and LEAF_SHARDS exported. Offset the queue from the exchange. Each uses its own STOP file. Publication uses hard links on the worker filesystem and tolerates existing candidates. Only the normal lift process writes the live journal. Private snapshots, hardware load and RDMA endpoints are excluded.
