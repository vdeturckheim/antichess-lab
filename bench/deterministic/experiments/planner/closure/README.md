# Search the parents left behind at earlier depths

After several passes through **1.c4 b5 2.cxb5 d6**, a deep queue can miss cheaper alternatives higher in the tree. We restored earlier decisions, searched their immediate unresolved parents and transferred the checked results to other move orders. The experiment found **3,909 distinct winning histories for the player to move** with 944,501 replay nodes. Such a win can eliminate a proposed reply. No new opening result follows from this count.

## Results

| Worker | Eligible histories | Local distinct FENs | Direct certificates | After full-history replay | Additional histories in merged books |
|---|---:|---:|---:|---:|---:|
| A | 3,300 | 2,926 | 754 | 877 | 888 |
| B | 3,928 | 3,280 | 1,168 | 1,437 | 1,498 |
| C | 3,707 | 2,951 | 678 | 822 | 883 |
| D | 3,731 | 3,040 | 672 | 773 | 930 |
| Total | 14,666 | 12,197 | 3,272 | 3,909 | 4,199 |

Distinct FENs are summed across workers. The last column measures the change in each cumulative book **after** including the parent certificates. Other earlier proofs can contribute to it. These are local counts of histories covered by replay. They cannot be added to estimate opening progress.

## Method

1. [Restore](restore.sh) the original queue and successive levels from frozen checkpoints. Check manifests, recover all completed attempts, keep the latest cumulative book and recompute the frontier.
2. [Select and search](sieve.sh) parents. Skip routes with solved ancestors, previously attempted parents and exact duplicates. Search one history per FEN in batches of 192 with eight CPU workers, weighted profile 14 and 150,000 slots per target. Replay candidate strategies at their destinations, including the history before the transposition.
3. [Merge](union.sh) the levels and replay all strategies against every local target. Preserve existing coverage. The [logs](results/) record batch sizes, expansions, elapsed microseconds and the before and after counts.

## Replay the published subset

The parent lists, representative keys, successful certificates and logs are public. The large campaign journals used for queue selection and the last column are outside this snapshot.

```bash
w=$(mktemp -d)
bash bench/deterministic/build.sh "$w/bin"
bash bench/deterministic/experiments/planner/closure/verify.sh "$w/bin"
```

The script regenerates FENs, checks the representative lists, replays the certificates from the initial board, tests membership and signs, and reports the distinct history and node counts. An unresolved search supplies no outcome.
