# Pooling open histories while the CPU searches

The [worker](../pool.sh) collects outstanding histories from multiple running searches on one Linux machine. It reads the latest completed attempt of each active track and interleaves the gaps. A file lock protects this worker's checkpoint. The original search owns its strategy and continues independently. Each resident GPU request combines jobs across the local tracks, grouping identical positions. A proof is checked at each full history before use.

For each batch the worker probes the local books, reconstructs already solvable parents, then tries the remaining parents on the GPU. Periodically it also generates every legal child of the unresolved parents, tries uncached histories and checks which parents can be proved from those answers. No uncovered reply is assumed to be a draw. Only verified proofs enter the books. Attempts, timeouts and scores are never evidence for a parent. The history list in `done` only suppresses a retry by this helper. The regular CPU search and GPU service can still investigate that history.

## What worked

Two sequential pilots used three batches per rank on four occupied GB10 systems. One pilot tried children after each direct pass, and one used just the direct pass. Both consulted the books. The measurements cover **different live gaps** as the search evolved.

| Pilot | Parent requests | Verified directly | Extra parents from children | Verified GPU rows | Sum of batch times |
|---|---:|---:|---:|---:|---:|
| 2, children every batch | 1,536 | 32 | 0 | 6,116 | 61.124 s |
| 3, direct | 1,536 | 55 | 0 | 55 | 27.337 s |

Across both trials the two checkers accepted **87 distinct parent histories**. These are subproblems in active strategies. The counts say nothing about how many moves are left to solve the opening. Batch time includes preparation, queueing, service, proof checking and book insertion, summed across machines. Intervals and final archival are excluded. The first pilot's child pass consumed about 20.1 seconds of summed GPU service without adding a parent in that sample. Its child proofs remain available for reuse. The live default tries children every 16th batch. These small trials do not establish the best interval or a speedup.

Every directory name gives pilot, zero-based rank and policy. Each includes compressed histories, checked proofs, a list of closed parents, the [scout](../../gpu/) timing rows prefixed with the pass name, a result row and checksums. Each result records Unix time, targets, parents closed by book composition, direct parents, additional parents, verified GPU rows, local elapsed milliseconds and policy. A parent is counted once. The replay script validates each batch and recalculates totals independently of the live SQLite books.

## Verify and deploy

Run the [Linux build](../../README.md) and use fresh output directories. Verification needs no GPU.

```sh
w=$PWD/build/cluster-bin
p=bench/deterministic/week/recovery
bash "$p/pool/replay.sh" "$w"
```

For a live example, use two existing campaign directories on the same rank, each with a `tracks` file, a `checked.db` and completed attempts. Set the [resident service](../../gpu/) paths and slot count for that worker. The worker writes verified rows to the listed books. Pass a Unix deadline in seconds. On the two ranks running the [next set of searches](../pawn/other/), append that campaign's directory as a third source.

```sh
WIDTH=192 INTERVAL=12 TURNS=50000 nice -n15 bash "$p/pool.sh" \
    "$w" "$owner" "$state" "$end" "$first" "$second"
```

For the pilot settings use `WIDTH=128 INTERVAL=1 TURNS=3` and `CHILD_PERIOD=1` for pilot 2 or 16 for pilot 3. Live gaps and book hits will differ. Each direct task gets 6.2 million slots. The child ladder uses 800,000 then 4.1 million slots. The worker pauses dispatch with less than 44,500,000 KiB available memory or 182,000,000 KiB free disk space by default. A STOP file in the state directory pauses at a batch boundary. Keep the state directory when resuming. Incomplete trial directories retain diagnostic data.
