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

## Doubling the resident arena for deep searches

We measured 32 versus 64 roots per launch at **15 million slots per position**, with the same material128 kernel and endgame index. Each worker used its 120 deep rows from [the archive misses](unseen.tsv.gz), bypassing the host archive. Both arms used the same 960-million-slot service. This compares launch widths on the larger allocation. The extra 480 million slots cost about 10.73 GiB per GPU for 20-byte nodes and 4-byte counters.

| Worker | 32 roots, seconds | 64 roots, seconds | Verified per pass |
|---|---:|---:|---:|
| A | 52.12 | 37.68 | 44 |
| B | 62.66 | 36.35 | 60 |
| C | 51.16 | 28.71 | 67 |
| D | 31.51 | 15.30 | 69 |
| Total | 197.45 | 118.04 | 240 |

[Raw measurements](paired.csv) sum two trials per width, including independent CPU replay. A and D started narrow, B and C started wide, and each worker reversed order on the second pair. First use includes service startup. All 480 path outcomes matched across trials, including the 240 unknowns. The **1.67×** ratio measures summed worker time on this workload. Concurrent searches were active. The effect on time to a complete opening proof remains unknown.

Build with `FRONTIER_DOUBLE=1 bash bench/cluster/critical/build-service.sh`. In an isolated service directory as described below, install the new server, request, search.db, gpu, plain and lift. Export the leaf paths and run the following with the repository root in REPO and the worker letter in ID.

```bash
gzip -dc "$REPO/bench/cluster/critical/unseen.tsv.gz" |
  awk -F '\t' -v id="$ID" '$1==id && $2=="deep"' | cut -f3- >deep
bash "$REPO/bench/cluster/critical/paired.sh" "$ID"
```

For live use set `RESIDENT_SLOTS=960000000` on the adaptive loop only with the double server and sufficient memory. The ordinary service supports `480000000`. The setting applies to fresh deep splits. An existing split finishes at its original width. The worker still checks memory headroom before each launch. A lower available memory reading after allocating the arena used to shrink some 15-million-slot jobs to eight roots, leaving much of the reserved memory idle.

## One launch for the 120 deep positions

The next [paired trials](full.csv) compared 64+56 roots with all 120 together on the same 1.8-billion-slot service. The material128 search budget stayed at 15 million per root. The 480 input paths, order reversal, replay and timing boundaries follow the preceding experiment. All statuses matched the preceding study and each other. Each pass verified 240 results and left 240 unknown.

| Worker | Two launches, seconds | One launch, seconds |
|---|---:|---:|
| A | 33.21 | 15.05 |
| B | 14.66 | 14.56 |
| C | 19.69 | 12.48 |
| D | 19.92 | 11.36 |
| Total | 87.49 | 53.45 |

The measured speedup was **1.64×** through replay. This ratio applies to the paired workload. The 64-root timings changed between studies. Concurrent loads varied and the separate benchmark service temporarily pushed available memory below the live workers' launch threshold, so some background searches waited. Trial zero includes startup, and A's initial two-launch run was especially slow. Even excluding the first trial of each width on every machine, the one-launch trials used less total worker time.

B was nearly tied. A [separate repeat](full-repeat.csv) with B starting at 64 instead of 120 took 31.15 seconds at 64 and 16.54 at 120, again with identical signs. This follow-up is excluded from the four-worker totals. To repeat B in this order, add B to the A|D case in paired.sh.

To reproduce, export `FRONTIER_FULL=1` for both the service build and paired.sh, using the same inputs and a new directory. The full arena takes about 40.23 GiB for nodes and counters, an extra 18.78 GiB over the double arena. Budget separately for the index, proofs and concurrent jobs. For a live worker with the full binary set `RESIDENT_SLOTS=1800000000`. Keep the memory checks enabled. The 120-row limit here comes from the deep input list.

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
