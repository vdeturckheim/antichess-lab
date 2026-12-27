# Critical parents and GPU endgame reuse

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
