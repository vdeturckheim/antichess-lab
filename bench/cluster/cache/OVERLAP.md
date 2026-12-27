# Where 1.e3 strategies reappear inside 1.c4 proofs

A frontier-only query missed a real source of reuse. The [5,168,723 target paths](material.csv) in the first cache experiment all had 9–21 pieces. The public [Lichess antichess files](https://tablebase.lichess.ovh/tables/antichess/) include six-piece giveaway and pawnless sets. No target was directly within that piece limit.

We then replayed the first 100,000 archived 1.c4 certificates per worker. This is a chronological convenience sample of completed proofs. It excludes failed searches. We compared **nonterminal** nodes against the subtrees of the 1,961 archived 1.e3 strategies used by [the cache experiment](README.md). For each board, side to move and en passant state we tried the shortest available JSON by bytes. We ran the array-board checker at the destination clock with the ancestor stack from the sampled proof. No earlier history outside that proof was available. We required the same outcome.

| Measurement | Count |
|---|---:|
| Sampled 1.c4 proof trees | 400,000 |
| Trees reaching a nonterminal position with at most six pieces | 67,666 |
| Trees with at least one successful 1.e3 substitution | 3,071 |
| Nonterminal board match occurrences | 40,248 |
| Successful replays | 40,246 |
| Rejected replays | 2 |

Every match had at most six pieces. Of the 40,248 matches, 36,662 had just two pieces. The counts include repeated occurrences. Each substitution was tested independently. We neither shortened the published certificates nor solved new roots in this test. [Counts by material](overlap-nodes.csv) and [counts by tree](overlap-trees.csv) report the repeated 1.e3 input once.

The [Watkins tree server](https://github.com/niklasf/antichess-tree-server) describes a 4.5 GB proof collection. Its linked compressed mirror returned HTTP 404 to our metadata request. Our input is only the lab archive. It cannot establish the overlap rate of the full Watkins collection or an exhaustive tablebase. A tablebase covers many more positions within its material classes than a single winning strategy visits.

## Reproduce

In each cache directory, using the original all.tsv, private/certificates.tsv and e3 files, set repo to the checkout path and run the following. The full research snapshots are private.

```bash
g++ -std=c++20 -O3 -mcpu=native -I"$repo" "$repo/bench/cluster/cache/overlap.cpp" -o overlap
./overlap >nodes.csv 2>trees.csv
awk -F'\t' '{split($2,a," ");n=gsub(/[a-zA-Z]/,"",a[1]);x[n]++}
    END{for(i=1;i<=32;i++)if(x[i])print i,x[i]}' targets
```

The next test should compare identical unsolved roots with and without a six-piece probe inside the search. Measure time through independent verification, including certificate reconstruction and replay. A candidate outcome alone cannot replace a proof under the current rules.
