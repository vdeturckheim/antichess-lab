# Last-reply search with transpositions

The resident graph registers a position once under its first path. A different sequence can reach the same FEN. Looking up unresolved children by path prefix can miss those links. These tools rank registered positions and never assign a game result.

## Build and check

On a Linux worker from the repository root, place the binaries outside the live graph.

```sh
d=bench/cluster/critical/leverage
c++ -O3 -std=c++20 -I. "$d/last.cpp" -o /tmp/last
c++ -O3 -std=c++20 -I. "$d/seed.cpp" -o /tmp/seedreach
bash "$d/test.sh"
```

The tests use synthetic scheduling records. They cover two parents sharing a target, repeated keys, mismatched clocks, missing siblings, sign conflicts and accepted-certificate filtering. A loader error or empty sample carries no game-theoretic meaning.

## Target results capable of settling a seed

```sh
REACH_COST=1 /tmp/seedreach latest.tsv seed >reach.tsv
cut -f1,2 reach.tsv | LC_ALL=C sort -u >tasks
```

[seed.cpp](seed.cpp) starts at each unresolved seed and asks in turn which individual search results could imply a win or a loss. The signs refer to the side to move. A winning node needs one losing child. A losing node needs every legal continuation to be winning. The scan regenerates moves and looks up each exact successor including both clocks and en passant. A missing registration counts as unresolved. A loss step can continue through a single unknown only when every other move is a registered win. A known losing child already settles the parent and takes it out of the sample.

Each TSV record gives the registered target key, FEN, required target sign, seed key, resulting seed sign and traversed path. REACH_COST adds the estimated assembly cost beyond the missing proof. This is a count of required parent nodes and sibling certificate nodes on the first traversed route. It excludes any extra cost from replay failures or reused positions with incompatible histories. Deduplicate the task pairs before search. Different seed rows can need opposite signs for one position.

By default only the last replies to branching parents appear. ALL_REACH=1 also lists other reachable registered targets including forced moves. The walk follows each FEN at most once per seed and sign. Fullmove counters and turn establish depth. The visited set bounds duplicate traversals. Results depend on the registered graph and the 216-character path limit. A different route to the same position may work better.

## Fill a smaller queue from the active graph

```sh
touch tried
LEVERAGE_EDGES=edges.tsv /tmp/last latest.tsv trees-joined/todo.tsv tried 384 96 >local
/tmp/last --audit latest.tsv edges.tsv accepted.csv
```

[last.cpp](last.cpp) inspects active branching parents with one open move. It finds their remaining active child through exact FEN, then deduplicates by position. The first argument to the selector is a status snapshot. The second is a depth-first unresolved frontier. The third contains tried keys, one per line. The fourth sets the cap. The fifth is accepted for compatibility with the Kd8 queue. Exit 4 means no fresh targets. Use the normal two-column output for the worker and keep the optional sidecar separate.

The default score rewards multiple parent opportunities and long possible propagation paths. LEVERAGE_SHALLOW=1 prioritizes proximity to the seed after hypothetical propagation. These are estimates based on active paths and open counts. Use seedreach to check actual legal siblings when a seed is at stake. LEVERAGE_REPORT=1 prints three extra fields per target, the closest registered parent key, total parent count and maximum possible further ancestor count. The sidecar has the same layout with one record per parent. Auditing only the closest-parent report can undercount shared targets.

The optional accepted.csv has rows of registered key, win or loss, and node count, as emitted by the existing Kd8 queue. The audit compares observed child signs and parent signs with the proposal. A closed parent is counted once. A consistent pair has opposite signs. This can include concurrent discoveries and is not independent proof verification.

## Pilot on one active worker

A Kd8 scan matched 3,231 last replies in roughly 1.5 seconds. Of those, 819 had a different registered path prefix. The graph yielded 2,671 distinct targets, 415 shared by multiple parents. The queue history already contained 2,402, leaving 269 fresh targets. A separate d6 scan matched 26,262 last replies, 6,038 with different registered paths. These counts come from changing live files on one worker. They are not cluster totals.

The stricter seed scan on that worker isolated 13 d6 targets. Seven could imply a Black win after 3.a4, three a Black win after 3.Na3 and three a White win after 3.g4, depending on the required child sign. The added assembly cost ranged from 4 to 43,000 nodes. None of these estimates certifies a seed. The corresponding Kd8 worker returned no candidates in default mode.

## Verification

Replay every returned certificate from the opening with the appropriate [d6](../campaign/audit.cpp) or [Kd8](../audit-gains.cpp) auditor before submitting it to the owning graph. A proof after a transposition can violate an earlier path's repetition constraints. Rebuild parent results using the normal graph verifier, then independently replay any claimed seed from its entire opening history. The graph can still decline a join because of a history conflict or assembly limit. Timeouts, missing inputs and over-budget proofs remain unknown.

## Four-worker CPU follow-up

The [compact DFPN implementation](../../../hard-search/compact.cpp) ran at most four low-priority single-threaded searches per worker. We used scale 6, slack 0, Black search depth 96 and no initial pool. The [measurements](cpu-summary.tsv.gz) include two overlapping sets.

| Set | Slots per task | Cache bits | Tasks | Expansions | Summed solver seconds | Verified |
|---|---:|---:|---:|---:|---:|---:|
| t1, last replies | 36M | 19 | 45 | 1,554,826,526 | 410.803 | 1 |
| t3, broader seed routes | 3M | 17 | 1,132 | 3,321,375,301 | 575.625 | 18 |

The single t1 win also appears in t3. An additional white-target run at 87M slots, cache bits 20, scale 6, slack 0, depth 128 and three allowed repacks found a 90,406-node White win at key `xc2c4b7b5c4b5d7d6b2b4a7a6b5a6a8a6`. A separate exploratory retry of 48 selected tasks at 38M found no new proof. The [19 distinct certificates](cpu-proofs.tsv.gz) passed full-history replay, totaling 303,874 expanded certificate nodes. Every result had the opposite sign to the proposed seed route. These prune attempts and do not establish any seed. Some certificates share subtrees or may already be present in the concurrent search.

Measurement fields are trial set, key, FEN, desired sign and the original comma-separated compact output. Times exclude disk writes and standalone opening replay. To reproduce a subset from the repository root on Linux in a fresh directory, use the following commands. A fresh run will have different timing under load.

```sh
set -eo pipefail
d=bench/cluster/critical/leverage
work=$(mktemp -d)
c++ -O3 -march=native -std=c++23 bench/hard-search/compact.cpp -o "$work/compact"
c++ -O3 -std=c++20 -I. "$d/../campaign/audit.cpp" -o "$work/audit"
gzip -dc "$d/cpu-proofs.tsv.gz" | "$work/audit" >"$work/verified"
test "$(wc -l <"$work/verified")" = 19
gzip -dc "$d/cpu-summary.tsv.gz" | awk -F'\t' '$1=="t1"{print $2 "\t" $3}' >"$work/tasks"
bash "$d/cpu-probe.sh" "$work/compact" "$work/audit" "$work/tasks" 36000000 "$work/probes"
```
