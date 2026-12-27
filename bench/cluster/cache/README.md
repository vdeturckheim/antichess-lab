# Reusing antichess proofs across openings

Four GB10 workers indexed their existing 1.c4 proof journals and queried each other over RoCE. In the frozen comparison **16,796 more registered paths resolved**. Every one of the seven search seeds remained open. This is a recovery experiment, with no claim of a new opening result or a measured speedup for solving the root.

| Worker | Target paths | Additional registered results | Of which joined | Imported and confirmed live |
|---|---:|---:|---:|---:|
| A | 1,275,653 | 4,934 | 871 | 4,928 |
| B | 1,341,825 | 3,075 | 558 | 3,060 |
| C | 1,099,667 | 4,683 | 770 | 4,656 |
| D | 1,451,578 | 4,104 | 663 | 4,074 |

The input combined active obligations and missing children of parents with one through eight open moves. We compared a private rebuild from the captured journal prefix against a rebuild with recovered certificates. Each result had to survive array-board replay. Among accepted hits, 1,543 registered positions and 4,616 missing children had only remote matches in this run. Many other hits were local. We did not isolate remote contributions to joined proofs. Results overlap previous [parent recovery](../../c4gpu/early/perfpressure/CLOSURE.md) experiments. The live search ran concurrently, so confirmation measures agreement and cannot establish causality.

[Worker measurements](summary.csv) include initial index build times of 60–184 seconds. [Peer measurements](wire.csv) use ranks 0–3 for A–D. A diagonal row is a local lookup. Times are concurrent, measured after connection and input preparation, and include destination replay and writing matches. They exclude graph propagation. We sent eight-byte fingerprints in groups of 8,192 and returned JSON only on hits. This uses two-sided rsockets on a trusted private fabric.

## Storage and correctness

- **Durable catalogue.** Each worker has a SQLite snapshot with a [position index](catalog.sql), paths, source openings, mover-relative outcomes and byte ranges in immutable evidence files. The first five FEN fields form the lookup key. Fullmove number is retained for reconstruction. The halfmove clock matters. A value of 0 means unknown, +1 a mover win and −1 a mover loss. No draw follows from an unsuccessful search. The import rejects conflicting solved outcomes. The four shards contain 5,481,998 solved and 3,969,551 unresolved 1.c4 rows in total, with possible overlap across shards.
- **Earlier work.** [e3.sh](e3.sh) replayed 1,961 lab-owned 1.e3 certificates comprising 7,418,703 tree nodes per worker. No subtree matched the 5,168,723 target paths in this pass. All four catalogues retain the same 1.e3 set. This sample excludes the full Watkins database.
- **Fast index.** Each 8 GiB file holds four candidate offsets per bucket, pointing into an append-only journal. Subtrees enter the index during source replay. Hash collisions, eviction, the 16 MB per-tree cap and response limits can cause missed hits. A lookup never proves an outcome by itself. Replay at the actual destination FEN and clock is mandatory. A joined parent replays the whole tree to check its history. A proof from a fresh position still needs replay from the opening before it can justify an opening claim.
- **Recovery.** Checkpoints contain the database, evidence files, seeds and frontier data. SHA-256 was checked on each replica using the source digest obtained separately via SSH. We restored all four database copies, ran SQLite quick checks and extracted and replayed a 1.e3 certificate from each. Keep the database and relative archive paths together. The checkpoint excludes the mutable index. Start with an empty index and no cursor when rebuilding from a different journal. The original journal must never shrink or be replaced under a running index.
- **Refresh.** The database is a point-in-time snapshot. New work stays in the live journals and round directories. The periodic job updates the fast index from complete appended rows, queries active paths and queues verified candidates. A new snapshot is needed to include later results in SQLite. The first concurrent import interrupted one tar snapshot. That worker restarted from its journal. Subsequent rounds use [refresh.sh](refresh.sh) so only the search worker installs loose proofs between batches.

## Reproduction

Use Linux, GNU coreutils and tar, gawk, SQLite 3, zstd, rdma-core development headers and a C++20 compiler. Use isolated copies of four compatible [worker directories](../../c4gpu/early/) with the mapped memo-enabled lift.base and replay executables. The full live journals are private. Never point the scripts at unrelated services. The protocol has no authentication and expects homogeneous machines.

Set repo to the absolute checkout path, rank to 0 through 3, and HOSTS to the four space-separated fabric IPv4 addresses in rank order. Start in each worker directory. Use fresh folders for each independent experiment. The preparation and merge steps below consolidate the commands used on the workers.

```bash
set -euo pipefail
p=$repo/bench/cluster/cache
mkdir cache27
cd cache27
bash "$p/prepare.sh" "$repo"
# Barrier here. Run exchange on all four machines at once.
timeout 160 ./exchange "$rank" 36233 ../trees/certificates.tsv
bash "$p/merge.sh" "$rank"
mkdir stage
cp ../latest.tsv live
./stage-tool live >delta
bash "$p/e3.sh" "$repo"
./catalog-tool >rows.tsv
sqlite3 results.db <"$p/catalog.sql"
bash "$p/lookup.sh" "$(head -1 e3/roots | cut -f2)" >example.json
```

The lookup returns a replayed certificate on stdout. Exit 3 denotes an unknown position. In a private copy with the solver stopped, run `bash install.sh` to link still-open paths without overwriting existing files. Then run `bash "$p/checkpoint.sh"`. To replicate, start `timeout 90 ./mirror-tool "$rank" 36412` together on the four ranks in fresh output locations. Verify replica.partial against the preceding rank's digest before renaming or extracting it.

For live operation preserve the existing lift wrapper as cache27/original-lift, create inbox, done and failed under cache27, then install refresh.sh as the executable lift in the worker directory. Run `bash loop.sh "$rank" "$start_epoch" "$end_epoch"` from cache27 with common times. Each 20-minute cycle uses a new port from 36700, checks resource headroom and retains the round files. Touch cache27/STOP on all workers to skip future imports and rounds. Inspect each round log for failures before reusing a result.
