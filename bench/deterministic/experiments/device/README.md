# Reuse a priority reduction once per parent

The last lane leaving a parent already reads every child to propagate proof and disproof numbers. It now also records the offset of the first eligible minimum and the tie count in two bytes of former padding. Visiting lanes avoid a full sibling scan at their next selection. They still partition the same quotas in the same move order. The logical node stays 20 bytes. Zero means scan normally, including newly grown nodes and counts above 255. Each root owns its tree. The countdown and final block barrier precede the next read. The service disables the optimization for shared or estimated trees. Endgame lookup, forced moves, terminal and draw checks, and the independent checker remain unchanged.

## GB10 trials

[120 Kd8 scout paths](roots.tsv) came from an existing 1.c4 wave. Independent replay reconstructed every input FEN from the initial position. For each policy and budget the harness compared every resulting certificate byte for byte across ten launches, then checked every copy independently with full prefixes. The first A and B launches warm up each pair. The remaining ABBA BAAB CUDA event timings cover only search, without external leaves. Unknowns remain unknown.

| Policy | 120 roots × 240k slots, A → B ms | 30 roots × 1M slots, A → B ms |
|---|---:|---:|
| bands128 | 57.03 → 38.31 | 322.51 → 232.47 |
| counter128 | 62.20 → 46.66 | 201.76 → 146.89 |
| negamax128 | 29.93 → 23.77 | 110.11 → 83.50 |
| material128 | 40.97 → 32.24 | 261.06 → 166.62 |

[Raw timings](results.csv) give 1.35× and 1.42× ratios of summed search times. Both arms proved 41/120 and 9/30 at the respective settings for each policy. End-of-budget allocation order causes tiny expanded-count variation even within a single arm. These positions strongly favor mover wins. Neither sample estimates a full-opening time.

[Resident smoke test](service.csv) used the production socket, input parser, private read-only endgame index and CPU replay on the first 48 paths at 240k slots. The test shrinks the arena and maximum batch width to keep allocations under 1 GB. Four independent processes ran in ABBA order, each after its predecessor exited. Summing the four policies after warmup across two passes per arm gave **218.85 → 178.60 ms (1.23×)** through in-service replay. All 24 requests, including four warmups and four shared-table smoke probes, returned 15 proofs each. An external prefix checker validated all 360 outputs separately, outside the timing interval. The test used two host threads alongside ongoing work. The production-size follow-up below includes the endgame index and the full arena.

## Results on four live GB10 services

Each service reserves a 1.8-billion-slot arena. The private kernel runs with the parent summary. Shared-table requests follow the previous selection path. We compared the same ordered batches before and after replacing the binary. On the 120 × 240k and 30 × 1M cohorts, the four policies on four machines took **3,107.23 → 2,341.68 ms** in total, a **1.33×** service speedup. This excludes warmups and the separate prefix checker. All 800 returned proofs per arm matched byte for byte. A fixed before-then-after order, concurrent jobs and small sample sizes limit the timing inference. See [live.csv](live.csv) and [live.sh](live.sh).

On [136 mixed paths](mixed.csv) × four policies with 12M slots each, private trees returned 444 signed results in 9.89 summed seconds and shared trees returned 446 in 14.86. Each worker ran a different policy. Signs agreed with the reference cohort. Counts include repeated inputs across policies.

## What to spend the saved time on

In [a pilot](queue.csv) on 2,289 Kd8 tasks, shared 4M returned 31 checked paths and private 5.5M returned 37. Seven paths were unique to private and one to shared. All six net gains came from one worker. Wave 289 includes repeats, so count each worker and wave once per mode. The two changes were confounded. The next four waves tested them separately.

[Four new waves](factor.csv) supplied **3,068 distinct paths** across workers A–D. Each input ran under all four combinations of table mode and 4M or 5.5M, with balanced launch order. We later tested 9M on the same inputs in alternating order. The service timer includes its own replay. The last column sums measured wall times through the wrapper, any retry, certificate extraction and a second checker. This includes contention from live jobs. The additional strict history audit ran offline and its time is excluded.

| Slots per root | Shared table | Checked paths | Service s | Wall s through second check |
|---|---|---:|---:|---:|
| 4M | off | 51 | 18.84 | 24.31 |
| 4M | on | 51 | 26.40 | 35.76 |
| 5.5M | off | 67 | 26.31 | 37.37 |
| 5.5M | on | 73 | 37.04 | 45.70 |
| 9M | off | 92 | 43.92 | 60.83 |
| 9M | on | 98 | 62.43 | 76.70 |

**Private 4M had the best rate. Shared 9M had the largest number of checked paths per wave.** During the campaign we chose shared 9M for the scheduled RDMA pulls with time to spare between waves. For saturated queues the throughput result favors private 4M on this sample. The 9M cap fits 192 roots in the full arena. Neither result measures time to an opening proof.

One input reached the same board twice on the way to the search root. Earlier checks covered the subtree and its intersections with history but missed repeats wholly inside the prefix. The default [Kd8 checker](../../../cluster/critical/audit-gains.cpp) now rejects that history. We removed the path in all six modes. The raw columns `verified` and `audited` preserve the earlier counts. Use `strict` for comparisons. A conservative exclusion leaves a path unknown. The union includes **99 checked paths** across the six modes, with 325,312 replay nodes counting shared work repeatedly.

## GPU retries on hard CPU misses

A separate [retry experiment](retry.csv) used the idle intervals between scheduled requests on the four full services. The input was different from the Kd8 waves. For the [3.Qc2 study](../planner/tactics/), we selected paths the CPU had attempted without resolving, kept only those still on a live route and chose one representative per FEN in priority order. A 12M material pass returned zero checked paths in 150 attempts. Four policies at 42M also returned zero across 663 attempts and 3.10 billion reported expansions. There were **200 distinct histories** overall. The CPU queues kept moving, so policy inputs varied. These results argue against indiscriminately retrying this class of misses on the GPU.

The four `*-retry.tsv.gz` files pair the request name with each key in order. Use `check --positions` to reconstruct FENs. Request `retry01` is the 12M pass. For the live [retry helper](retry.sh), supply the native binary directory, full service owner, planner workspace and a new output directory. Set `SLOTS` and `POLICY` to vary the cap and algorithm. The helper only requests the existing socket and writes replayed evidence into its own directory.

## Reproduce from the repository root

```bash
set -eu
d=bench/deterministic/experiments/device
b=$(mktemp -d)
nice -n15 bash "$d/build.sh" "$b"
nice -n15 bash "$d/bench.sh" "$b"
for mode in mini-baseline mini full
do
  nice -n15 bash "$d/service.sh" "$b/$mode" "$mode"
done
# With absolute LEAF_INDEX and LEAF_SHARDS for a read-only local snapshot
nice -n15 bash "$d/smoke.sh" "$b"
```

Use Linux, CUDA targeting sm_121, GCC with C++23, Bash and GNU sed. No index or shards are distributed here. The kernel comparison is self-contained. Output directories are unique to each run. A device probe waits for available memory and low reported utilization before each group.

Use `bash "$d/verify.sh" "$BIN"` with the [native tools](../../README.md) for offline verification. This replays the eight pilot differences and all 99 later certificates in both abbreviated Kd8 and full opening format. It also tests rejection of the unsafe prefix.

To retime, set the absolute path to this directory in `DEV` and run in the socket owner directory with the same read-only endgame environment and the updated `pull/audit-gains`. The wrapper and index are prerequisites for the service trials. Repeat for A–D. The queue inputs are headerless TSVs with worker, wave, path and FEN. For an individual pilot wave, select its rows and pass columns three and four to [queue-test.sh](queue-test.sh).

```bash
bash "$DEV/live.sh" "$BIN" "$OUT/normal"
POLICY=material128 SLOTS=12000000 bash "$DEV/live.sh" "$BIN" "$OUT/mixed" mixed
bash "$DEV/factor.sh" A "$OUT/factor" >"$OUT/rows.csv"
```

## Staging the full service

Only `$b/full/server.full` uses the 1.8-billion-slot persistent arena. Build in the same source revision as the worker. Verify that it already uses this arena, the stock socket protocol, FAST_TICKETS and the same index layout. Keep request, cold, search.db and all client wrappers unchanged. Identify the directory owning the real server and .frontier, since several lanes can share both. Back up the existing binary and atomically rename a staged copy on the same filesystem during a maintenance window.

```bash
# owner is the directory with the real binary, not a symlink.
test -f "$owner/server" && test ! -L "$owner/server" || exit 1
backup=$(mktemp -d "$owner/.device-backup.XXXXXX")
cp -p "$owner/server" "$backup/server"
install -m 0755 "$b/full/server.full" "$backup/next"
cmp "$b/full/server.full" "$backup/next"
mv -T "$backup/next" "$owner/server"
```

An existing process keeps its old executable. Let every client drain, then wait for the service's 180-second idle expiry and the owner lock to release. The ordinary client starts the new server on the next request. Never launch another full arena alongside the resident owner. Confirm the new executable inode, check the service log for cold fallbacks, compare full-prefix results and monitor wave times. Roll back with `mv -T "$backup/server" "$owner/server"` and the same drain procedure.
