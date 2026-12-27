# Critical parents and GPU endgame reuse

See [Persistent workers and dynamic scheduling](SERVICE.md) for four-worker results, independent replay and deployment commands.

[Wider CUDA launches](FUSION.md) reduced summed time through independent replay by 58% on 2,400 tasks missed by the host archive.

The metric is a verified change in a parent that matters to the [White strategy](../../../proving-c4/kd8/candidates/). A hint, a cache hit and a timeout cannot settle a position.

## Scheduling

For each unresolved candidate, [Cascade](../../c4gpu/early/perflab/cascade.hpp) simulates both outcomes up its UCI path. A losing child immediately wins its parent. A winning child closes its parent as a loss only if this was the last unresolved reply. Stop at any missing, already settled or branching boundary that cannot close. This counts one represented path, so additional transposition effects may be missed. Convert the average log proof/disproof ratio into a heuristic White weight. Reward the log of the possible chain length, favoring White. Keep the existing per-stem quotas and fixed jitter file. The separate lift and replay stages decide actual outcomes.

With CASCADE_STATUS unset, the selector passed 147 ordered comparisons and four paired rejection tests. With the same frozen inputs, two runs per worker matched byte for byte. A pilot took 96 picks per arm per worker at width 17. Both arms used the same retry history. Overlaps were 22, 22, 3 and 31. We searched each union once at 3M slots per position, bands256. Joining only the selected certificates to their immediate unresolved parents produced **one verified parent for cascade and zero for baseline**. The one win was below 12.Nh3. This small result cannot establish a rate advantage. Private mutable search snapshots are excluded.

Four isolated follow-ups use deep selection with CASCADE_STATUS=latest.tsv and ordinary scout selection. Two start at the shared [16...Ba1 and 16...Bc3](../../../proving-c4/kd8/ra3/) gaps, and two target the missing replies under 12.e3 and 12.Kd3. Each has its own journal. A position resolved in isolation must be composed and checked against its ancestors before changing opening coverage.

## Endgames

The index packs piece type, color, square, en passant file and turn for four to six pieces. It holds 2,644,352 distinct keys in a 96 MiB table. The clock is deliberately omitted for retrieval. A candidate hit terminates that GPU subtree provisionally. Host replay loads the indexed JSON fragment read-only, restores the actual ancestors and clock, and requires a matching verdict and complete parse before emitting it. The complete certificate then goes through independent replay. Rejected candidates are unknown. [search.sh](search.sh) retries rejected solved roots with the plain executable. Its CSV is the first pass, with retry CSV on stderr and combined verdicts in SCORES.

[Raw paired runs](wall.csv) use four 512-row samples from [already winning parents](parents.cpp) in private proof journals, with four to seven pieces and multiple choices. Inputs are included as A through D. They measure reuse with favorable overlap. There is no held-out generalization claim. Each worker ran ABBA or BAAB with 100,000 slots per position, bands256 and two host threads, under concurrent search load. Wall time includes process launch, index load where applicable, retry, output and separate replay. Times are sums of individual jobs, excluding index construction. Each row below covers 4,096 attempts including repeats.

| Round | Probe policy | First-pass expansions | Verified | Wall seconds |
|---|---|---:|---:|---:|
| 1 | Plain | 647,349 | 4,088 | 5.279 |
| 1 | All moves with retry | 83,988 | 4,096 | 7.374 |
| 2 | Plain | 647,351 | 4,088 | 4.954 |
| 2 | After pawn moves and captures | 417,208 | 4,090 | 4.822 |

The broad probe cut first-pass expansions by 87% but cost 40% more wall time. Six roots per 2,048 needed fallback. The narrower policy avoided those retries and had a small aggregate lead driven by one shard. Repeat on dedicated hardware before drawing a speed conclusion. Round one used unconditional probing in the experimental build, now available with LEAF_QUIET=1. Round two limits lookups to irreversible moves by default. Ordinary builds omit the database.

## Reproduction

From the repository root on a GB10 running Linux, set LEAF_SHARDS to a directory of four numbered immutable archives. Each contains results.db with solved(position,verdict,start,bytes) and private/certificates.tsv with byte-addressed JSON fragments. Use a matching snapshot. The private 2.66M-record database is required to reproduce hit rates. The opening certificate audit has no such dependency.

```bash
set -euo pipefail
p=bench/cluster/critical
r=bench/c4gpu/early
b=build/critical
mkdir -p "$b"
g++ -O3 -std=c++20 -I. "$p/test.cpp" -o "$b/test"
"$b/test"
g++ -O3 -std=c++20 -mcpu=native -ffp-contract=off "$r/perflab/rank-fast.cpp" -o "$b/selector"
g++ -O3 -std=c++20 -I. "$p/index.cpp" -o "$b/index"
for i in 0 1 2 3; do
  sqlite3 -readonly -tabs "$LEAF_SHARDS/$i/results.db" "select $i,position,verdict,start,bytes from solved"
done | "$b/index" >"$b/db.tmp"
mv "$b/db.tmp" "$b/db.bin"
export LEAF_INDEX="$PWD/$b/db.bin" LEAF_SHARDS
cp "$r/build.sh" "$b/"
GENERATE_ONLY=1 bash "$b/build.sh"
flags=(-std=c++20 -O3 -arch=sm_121 -I"$PWD/tests" -DBATCH_PROOF_CAP=131072 -DFAST_TICKETS -Xcompiler=-mcpu=native,-fopenmp)
nvcc "${flags[@]}" "$b/batch.cu" -o "$b/plain"
nvcc "${flags[@]}" -DLEAF_CACHE "$b/batch.cu" -o "$b/search.db"
g++ -std=c++20 -O3 -I. "$r/lift.cpp" -o "$b/lift"
cp "$p/search.sh" "$b/"
gzip -dc "$p/A.tsv.gz" >"$b/tasks"
cd "$b"
run=$(mktemp -d)
mkdir "$run/trees"
export OMP_NUM_THREADS=2 PROOFS="$run/trees" SCORES="$run/scores"
bash search.sh 100000 0 bands256 <tasks
./lift "$run/trees" "$run/checked" tasks <tasks
```

For plain runs invoke ./plain instead of bash search.sh. Use a new directory for every arm. To use [rank.sh](rank.sh) as rank.native, place selector beside it in an isolated adaptive worker and provide its fixed rank.jitter. The scheduler operates only on immutable snapshots during a call.

## Sharing proof fragments across workers

The [first bridge sample](bridge.csv) queries each active queue and its unregistered children against all four existing search journals over RDMA. The receiver replays each proposed fragment at the destination clock. For each key we retain a shortest accepted JSON and lift a private copy of the registered graph extended with the queried positions. There were 40,872 matched paths summed across lanes, including siblings beyond the current queue. Among previously open snapshot rows, 354 received direct results and 154 received joined results. The snapshots were taken while workers continued searching. These counts include possible concurrent rediscoveries and transpositions.

A second stage builds a compact 256 MiB index of replayed subtrees. The [prefilter](prefilter.sh) uses [probe.cpp](probe.cpp) to check complete strategies before spending GPU time. In the sampled batches, 2,867 of 20,854 tasks (13.7%) bypassed CUDA. These are task counts, not wall-time savings. The two bishop workers additionally shared each other's snapshots. The [shared rook experiment](../../../proving-c4/kd8/ra3/shared/) then added a combined 1,454 certificate records including joins to their next index. Some may duplicate earlier records.

For two workers starting after 16...Ba1 and 16...Bc3 respectively, write c1 and a3 respectively into their private shared.owner files. The rank wrapper reserves up to a fifth of each selection for the assigned rook destination and leaves the other destination to its peer. Every fourth wave is unrestricted. The offsets in rank.sh are specific to these UCI paths starting at xe8d8. The test on frozen inputs returned the same ordered 120 picks twice on each worker, including 24 on its assigned route.

### Build and run privately

From the repository root, generate the White DAG checker and test conversion of the previously published 17...Kd6 continuation. This recovers a known result. It prevents a worker from rediscovering it.

```bash
set -euo pipefail
b=build/critical
p=bench/cluster/critical
CHECK_ONLY=1 bash bench/fairy/white.sh "$b/white"
g++ -O3 -std=c++23 -I"$b/white" -Ibench/hard-search -I. "$p/unfold.cpp" -o "$b/unfold"
"$b/unfold" '7r/5p1p/P2kp3/2P5/8/2R5/4PPPP/3K1BNR w - - 1 18' \
  proving-c4/kd8/ra3/streams/g7c3a3c3e7d6.dag >"$b/kd6.json"
flags=(-std=c++20 -O3 -mcpu=native -DCOMPACT_REPLAY_INDEX -I.)
g++ "${flags[@]}" bench/cluster/cache/build.cpp -o "$b/build"
g++ "${flags[@]}" "$p/probe.cpp" -o "$b/probe"
g++ "${flags[@]}" bench/cluster/cache/exchange.cpp -pthread -lrdmacm -o "$b/exchange"
```

Run build with a path-to-FEN TSV and its append-only certificate journal inside a new private directory. Keep index.bin and certificates.tsv together and freeze this directory before pointing archive at it. Never pair a cursor or index with a different journal. In the worker, install prefilter.sh as search, search.sh as gpu, import.sh as lift and the original checker as lift.base. Provide probe, plain and search.db. Create incoming on the same filesystem as trees. The prefilter logs hit and task counts in reuse.log. Its GPU CSV describes only misses. The importer runs at the worker's normal lift boundary. It moves only pending, registered candidates from incoming, leaving replay and propagation to the worker. Other processes never write the active proof journal.

For ongoing four-way exchange, put the compact build and exchange executables in each worker's private share directory. Run `bash share.sh RANK START END` there using ranks 0 through 3, common Unix epochs and HOSTS set to the four private RDMA addresses in rank order. The first round used 44,357 active paths and staged 51 candidate keys after within-worker deduplication. Subsequent rounds query active paths every 600 seconds until the deadline. The private network must be trusted. The initial one-hop benchmark used the larger existing indices and separate copies of the graphs. Its private inputs are excluded.
