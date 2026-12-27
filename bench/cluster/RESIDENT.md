# Reuse CUDA allocations across a distributed queue

On four busy GB10s, a shared queue of twelve 192-position batches finished in **9.33 seconds on average** with resident search workers, down from **12.08 seconds** with a new CUDA process per batch. That corresponds to 26.6 versus 20.5 checked certificates per second, a 29.6% increase. The four runs included the first CUDA initialization and finished with independent replay on the coordinator.

| Input paths | Batch | Assignment | New process, seconds | Resident, seconds |
|---:|---:|---|---|---|
| 768 | 64 | Dynamic | 6.93, 7.14 | 6.18, 5.48 |
| 768 | 96 | Dynamic | — | 3.65, 4.04 |
| 768 | 192 | Fixed | 3.33, 4.65 | — |
| 2,304 | 192 | Dynamic | 13.46, 10.71 | 10.90, 7.75 |

[Short measurements](short.csv) and [long measurements](long.csv) list every trial in order. The 96-wide and fixed 192-wide rows explore alternative configurations. Each matched comparison has only two observations per arm. Production searches continued. The long timings overlap and the queue assigned different numbers of batches to individual workers. A repeat under controlled load would help separate scheduling and CUDA initialization costs.

## Proof checks

All eight short verdict files matched the [original benchmark](README.md) exactly. The long input includes those paths plus two more saved batches per worker. It contains 2,304 distinct path keys and 2,303 unique FENs. Every long run returned the same [verdicts](long-verdicts.tsv.gz), including 243 wins and five losses for the mover. The other 2,055 distinct positions remain unknown. The standalone CPU verifier replayed [all 248 certificates](long-certificates.tsv.gz) from the first resident trial. These are archived test cases. Their counts cannot be added to the short results or used as a completion estimate for 1.c4.

## Implementation

Each node runs one host process with a CUDA context and a fixed-width device arena. The first request allocates the buffers. Later requests reuse them and invoke fresh search kernels. Search results, clocks, host proof records and replay directories start fresh. Changing batch width inside the process fails. Each batch still passes local CPU replay before the worker returns its journal over RDMA. The coordinator independently replays the combined output. Device memory remains local to each node.

The resident build fixes bands256, FAST_TICKETS, three million nodes per root and two worker CPU threads. The CSV labels cold and hot refer to process lifetime within a trial. The benchmark has no cross-trial cache. The live production scheduler was left unchanged.

## Reproduce

Run `bash bench/cluster/check.sh long` from the repository root for CPU-only verification. For the cluster test, first follow the [build instructions](README.md#reproduction) through creation of search.cuda and lift.base on each machine. From the repository root set d to that build directory, export HOSTS as before and assign rank 0 through 3. Run the same case on all nodes together, starting rank zero first. Use a fresh directory for each case.

```bash
set -euo pipefail
case_name=long
binary=$(bash bench/cluster/build.sh)
testdir=$(mktemp -d "$d/resident.XXXXXX")
cp "$binary" bench/cluster/{run.sh,resident.sh} "$testdir/"
p=bench/c4gpu/early/auxiliary
if [[ $case_name == long ]]; then
    gzip -dc "$p"/{A,B,C,D}/aux{1,3,4}.tsv.gz >"$testdir/tasks"
else
    gzip -dc "$p"/{A,B,C,D}/aux1.tsv.gz >"$testdir/tasks"
fi
cd "$testdir"
bash resident.sh "$rank" "$case_name"
```

The short run used the original 768-row input guard. The long build relaxed that guard to accept both fixture sizes and checked the returned row count against the selected size. The launcher verifies fixture hashes before either run.
