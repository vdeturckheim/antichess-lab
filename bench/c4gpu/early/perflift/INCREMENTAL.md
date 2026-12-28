# Incremental verification and scheduling

The [resident prototype](RESIDENT.md) keeps positions and edges in RAM. The [new patch](incremental.patch) also keeps validated joins. A direct certificate still needs replay or a matching memo digest. A changed witness, a newly linked child or a removed proof triggers another check. We scan vertices from deeper to shallower using full FEN move counters. Every parent observes a changed child before using it. Unchanged joins require a matching digest over the FEN, JSON, sign and cost. Missing or damaged derived files trigger reconstruction. New joins pass the existing replay, cycle, clock and size checks.

We still read the graph prefix, scan the journal, check edges and serialize the active frontier. The saving comes from reusing unchanged results and avoiding repeated move generation and proof assembly. The publisher must still replay a solution from its opening history.

## Four GB10 workers

In [four isolated comparisons](incremental.csv), 4,163,859 registered paths produced 34,046 joined strategies. The deployed one-shot build started with its own warm memo and the new session started cold. After warm-up a refresh took 25.70 summed seconds versus 78.98 seconds for the deployed build, a **3.07× refresh speedup**. The cold session took 43–64 seconds per worker. The final pass deliberately corrupted one derived JSON per private copy. All three passes matched the reference status, todo list, children and proof files byte for byte, excluding build-specific memo files. CPU and GPU contention varied, and the reference ran first.

[Two growing snapshots](incremental-growth.csv) added 4,320 paths and replayed 1,305 new certificates. The incremental pass took 14.50 summed seconds and the subsequent one-shot build took 44.67 seconds. All output comparisons passed. Both tests used packed journals copied during stable windows. Loose proofs were excluded.

## Pipeline

The [loop generator](pipeline.sh) starts deep ranking while the GPU processes scout jobs. The two batches use the previous verified snapshot, so fresh scout results can affect the next wave. One foreground writer submits both sets of jobs in order. A single refresh after both batches replaces two refreshes. A provisional search answer never updates a proof sign on its own.

The d6 workers run the resident verifier. The initial Kd8 rollout retained its one-shot verifier and import wrapper. The follow-up below adds resident verification to that study. The two lanes share GPU resources. Each has a separate checkpoint and worker lock. The previous loop is kept locally. Creating incremental.stop makes the d6 loop leave the session and use the original verifier. On a failed session read the loop also sets the flag and retries through that verifier. A changed graph prefix ends a resident session. Keep the checkpoint and journal if any recovery check fails.

## Reproduce

Use a Linux GB10 with GCC, GNU patch, OpenMP and libcrypto.so.3. From the repository root run the synthetic comparisons including prefix rewrite, rollback, alias, append and invalid certificate checks.

```bash
p="$PWD/bench/c4gpu/early/perflift"
INCREMENTAL=1 bash "$p/resident.sh"
INCREMENTAL=1 SANITIZE=1 bash "$p/resident.sh"
```

The full input snapshots are private. In a trusted [d6 worker](../../../cluster/critical/campaign/) with spare disk, build to an unused name before the first installation. Keep the same binary during benchmarking and use. The memo binds its digest to the build.

```bash
bash "$p/incremental.sh" inc1
nice -n 8 bash "$p/incremental-pair.sh" pair1
# After both the journal and graph have grown
(cd pair1 && nice -n 8 bash "$p/incremental-growth.sh")
bash "$p/pipeline.sh" loop48 loop.inc
```

Switch loops only with the original worker stopped at a batch boundary and adaptive.lock held. Keep a backup, record methods/current in inc.before, and use the existing supervisor, deadline and memory guards. An optional compatible memo from pair1/joined can be used before running the growth comparison. The original journal always remains authoritative. Keep inc1 absent on workers with custom imports unless their staging step has been integrated and tested.

## First live waves

[Raw measurements](live.csv) cover four waves per worker before and four after, omitting the boundary wave. Each block covers all four budget classes. Run `bash "$p/live-sample.sh" A` in the first worker, changing the label for other workers. The d6 workers took **881 → 299 summed worker-seconds** for 16 waves in each window (55.1 → 18.7 seconds per wave). Verified parent joins went from 59 to 66. No seed or immediate reply closed in either window.

This is a short operational comparison. The pilot changed both scheduling and graph maintenance. Different policies, cache warmth, concurrent snapshot measurements and restarts of the second lane affected the comparison. Some post-change waves had less GPU contention. A 2.95× increase in wave throughput cannot establish a corresponding improvement in time to an opening proof.

## Kd8 follow-up

The [same three-pass check](kd8.csv) on 8,204,203 Kd8 paths and 12,648 joins matched the one-shot results across all four workers. A warm refresh took 40.69 summed worker-seconds compared with 65.79 seconds for the reference (1.62×). Each isolated copy recovered the deliberately damaged derived proof. The slowest cold replay took 104 seconds. The concurrent searches and fixed test order limit inference about live speed. These times measure verification and graph output only.

To preserve incoming proof exchange, [import.sh](../../../cluster/critical/import.sh) accepts a stage-only option. Before a resident refresh it admits only registered open paths with no existing loose witness. The resident verifier checks them before assigning signs. The original lift wrapper remains in place for one-shot fallback. If the incoming directory exists and the staging executable is missing, the worker uses that fallback.

Run `bash "$p/check-import.sh"` before deployment. Build the candidate away from a running loop, run the paired test in a separate directory, and use the loop generator on the original unpipelined loop. Under the worker lock install the updated import.sh as stage-incoming with mode 755, the checked binary as inc1, and its matching tested memo as above. Keep the original deadline, storage guards and restart supervisor. The resident binary is shared by version only. Every worker retains its own session and memo.
