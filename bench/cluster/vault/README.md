# Recoverable antichess journals

The catalogue and the live search have different recovery points. Each of four workers has a private copy of all four [catalogue archives](../cache/README.md) and a separate series of compressed journal segments for each worker. The catalogue archive includes the evidence files needed by SQLite. The live series starts at byte zero of the production journal. Do **not** append it to the catalogue's journal, which has its own extra research records.

## Restore drill

On 27 December 2026 every machine restored a different worker's journal and registration list from two generations in an empty directory. Each replay ran with an empty memo and checked the proof trees before propagating results. Across all workers the checker verified **5,490,468 path records**. These include repeated positions. The [measurements](drill.csv) separate local backup elapsed time, remote-shard reconstruction and CPU replay. The first incremental interval was short and one worker had no new data. Backup costs exclude network replication and daily integrity checks.

All four copies of each original archive matched the independently collected SHA-256 digests. Each archived results.db matched the corresponding original database byte for byte. The live catalogues passed SQLite integrity checks. The [fixture test](test.sh) exercises partial writes, truncation, rollback against a known tip, damaged compressed data, idle capture and rejection of an existing restore directory.

## Operator notes

Use Linux with Bash, GNU coreutils, util-linux, rsync, OpenSSH, zstd and sqlite3. From a worker directory create cache27/vault with permissions 0700. Place the scripts there. Record its zero-based worker number in rank. The private peers file has four lines, each containing a trusted SSH host and a home-relative vault directory separated by a space. Host keys must already be trusted. Keep private routing and archives outside Git.

Put a verified copy of each original archive in base0.tar.zst through base3.tar.zst. Record the four source digests in bases.sha256 using sha256sum format. Run bash protect.sh on each machine. The deployed per-user cron entry runs the following every five minutes with a private working directory.

```sh
cd "$VAULT" && nice -n 15 ionice -c3 bash protect.sh
```

The job snapshots complete newline-terminated prefixes of trees/certificates.tsv and all.tsv, then pulls missing generations from the other workers. It checks the seed, file identity, byte offsets and the preceding 64 KiB at each cut. It expects append-only input. After changing files or restarting from a restored copy, begin a fresh series and retain the old one. Only complete segments are published. An interrupted pull can catch up at the next cycle. Loose JSON and unfinished GPU work are outside the backup until journalled.

Check health for a recent successful run, scrub for the last daily integrity check, and failure-* for errors. The job also logs failures to the local system logger. Check cron separately if health stops advancing. Create PAUSE in the vault to suspend scheduled runs. No published generation is pruned automatically. Captures and pulls require at least 100,000,000 KiB of free disk. Local read-only permissions and hash chains help detect accidents. All machines share an administrative domain. There is no off-site or immutable backup in this setup.

## Recover to a new directory

Obtain the latest expected manifest digest for the desired rank from a separately trusted copy of the same generation. Run these commands in the vault. The replay executable path assumes the original worker layout.

```bash
set -euo pipefail
: "${EXPECTED:?manifest digest required}" "${rank:?rank required}"
export EXPECTED
bash restore.sh "$rank" recovery
test -s recovery/READY
OMP_NUM_THREADS=2 ../../lift.base recovery/trees recovery/checked recovery/seed <recovery/all.tsv
```

The optional EXPECTED value in the low-level script protects against a missing suffix. Without it, restoration checks the chain up to the last available generation. Inspect replay output before resuming any search. Recover the SQLite snapshot separately by verifying bases.sha256 and extracting the selected base archive into a fresh directory. Keep its relative paths intact. Do not overwrite a live database.
