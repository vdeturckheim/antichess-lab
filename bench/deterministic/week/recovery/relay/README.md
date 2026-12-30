# Can active searches share the inside of a proof?

The first four-worker exchange replayed **3,950 distinct opening histories**. It produced 3,966 records across destination books. Of those records, 115 covered sampled gaps, 502 covered ancestors, and 3,349 covered immediate children. **No tracked root closed in this exchange.** A certified loss for the proposed winner can invalidate a plan. These counts measure resolved positions of either sign.

## Replay the published results

Use the [Linux tools](../../build.sh) from the repository root. These commands need no GPU, databases or network. The fixture recovers an interior of a nine-node tree through another rook order, reconstructs its parent and leaves the knight capture unresolved. It also checks malformed input, repeated history and reimport.

```sh
p=bench/deterministic/week/recovery/relay
w=$PWD/build/cluster-bin
bash "$p/test.sh" "$w" build/relay-fixture
bash "$p/replay.sh" "$w" build/relay-replay
```

The [first batch](first/) contains one directory per rank. Each evidence file is a Zstandard stream of full-history key, tab, JSON strategy. The corresponding keys file records book, origin, history, sign for the player to move, unfolded size and relation to the request. Replaying all records visits 6,597,798 nodes. Histories can share a board and a single certified ancestor can subsume many descendants.

| Origin | Records | Meaning |
|---|---:|---|
| R | 2,370 | A source book already had a certificate for this board at the root of a tree |
| I | 1,478 | The matching proof came from strictly inside a source certificate |
| P | 118 | A parent was composed using a new child, with checked siblings when required |

The counts refer to the selected witness, with no claim that an interior was the only way to reach the result. The first pass requested positions around 12,259 gaps, up to 256 per track. Each of 2,316,169 donor records was replayed, totaling 312,293,063 visited nodes. There were 324,541 distinct requested board keys. Two candidate transfers failed history safety checks. The live indexes accepted 3,528 primary inserts or replacements. A primary index keeps a short witness per board and can preserve other histories separately. Concurrent searches continued to write during the pass.

| Rank | Ask (ms) | Mine (ms) | Match (ms) | Install (ms) |
|---|---:|---:|---:|---:|
| 0 | 480 | 46,009 | 4,632 | 2,544 |
| 1 | 593 | 35,310 | 4,495 | 2,009 |
| 2 | 653 | 36,336 | 7,393 | 6,694 |
| 3 | 632 | 38,127 | 5,176 | 2,015 |

Each elapsed time covers one phase on a busy machine, including its own transfers. They exclude pauses between phase launches. The numbers do not measure a change in time to an opening proof. Raw timings, donor statistics and destination counts are in `time.tsv`, `mining.tsv` and `books.tsv`. The latter's limited field counts offers skipped for memory. The source books stay private and change while searches run. The included proofs can be checked exactly without reconstructing those books.

## Protocol

1. Collect the most recent completed round of each selected 1...Nc6 search. Enumerate each selected history, its prefixes back to the track root and their legal children. Omit boards already indexed by that destination. This optimization can miss a more compatible history.
2. Exchange fixed-width 34-byte board identities including side and en passant. Each worker scans its local books with read-only SQLite snapshots, replaying from the original move history. The collector selects small nonterminal witnesses at requested positions. It keeps one short candidate per board, up to 4 MiB per tree and 512 MiB of payload per pass. If a selected candidate fails, other possible witnesses can be missed.
3. Reconstruct targets from the initial position. Replay the candidate with the actual prefix and move clock. Visit parents bottom up. One losing child proves a win. A loss requires all legal moves to win for the opponent. A missing, cyclic or rejected child stays unresolved.
4. Compare independent array and bitboard replays, checksum each bundle and repeat both replays before transactional insertion. No job changes another search's proposal. A failure can leave a partially installed wave of individually checked records. A future wave can reuse them.

## Run with four configured Linux workers

On each host use the existing week workspace and a private peer configuration as in [share.sh](../../share.sh). The four ranks must agree on order and have SSH access to each other. The launcher assumes the week tools are in `v15`, the audit and campaign directories under the week workspace and the same relative path from each home directory. Keep the peer list and live databases outside source control.

```sh
base=antichess-lab/build/week
p=bench/deterministic/week/recovery/relay
home=$HOME/$base
mkdir -p "$home/relay"
cp "$p"/{run,cycle.sh,loop.sh} "$home/relay/"
cp "$w/relay" "$home/relay/relay"
ln -s "$vault" "$home/relay/vault"
# Run this only on rank 0. Set end to the campaign deadline in Unix seconds.
bash "$home/relay/loop.sh" "$base" "$end"
```

The default interval after a pass is 1,800 seconds. Set ONCE=1 for one wave. A STOP file in the coordinator's relay directory prevents the next wave. A rank below 42,000,000 KiB available memory or 180,000,000 KiB free disk can defer the run. Two readers per machine are the default. Keep the compressed evidence and logs. Only intermediate bundles are discarded on success. Use `bash "$p/export.sh" "$w" "$home/relay/$wave" "$fresh"` on each worker to export a successful, nonempty run.
