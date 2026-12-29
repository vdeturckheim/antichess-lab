# Replaying proofs across aliases

The registered graph can store a different move sequence from the one emitted by its todo file. Looking only for the todo key in the status file strands valid results. In a Kd8 sample, 14 of the first 15 alternate en passant matches had this problem.

[remap.cpp](remap.cpp) reconstructs the input board, turn, en passant square and both clocks from the source path. It finds open registered keys by full FEN, then reconstructs the destination independently and replays the proposed strategy with the opening history. [rescue.sh](rescue.sh) runs the existing independent checker again before any optional staging. It never overwrites a proof, removes an input or writes a journal. Search and propagation remain with the normal worker.

## Observations on one Kd8 worker

* Of 3,139 queued JSON files, **1,290** remapped to registered open positions, with 1,037 mover wins and 253 losses. Lookup and destination replay took 1.82 seconds and the second audit 2.64 seconds on one lightly scheduled CPU thread, excluding snapshot and staging I/O.
* The next graph matched all 1,290 signs. Replaying the one-child winning parent of every loss from the opening produced 253 distinct witnesses. Of those parent paths, 19 were also present as open exact keys in the earlier graph and confirmed closed in the next graph. The status snapshots showed a total of 36 immediate parents and four additional ancestors changing from open to resolved. Other searches continued during this interval. The shortest affected key had length 25, with no seed or immediate child closed.
* These are recovered subproofs. The unresolved opening still needs a complete strategy. No claim of novelty follows from a cache miss.

## Alternative cache queries

[alternates.cpp](alternates.cpp) tries the existing compact index first, then other en passant states, then optional horizontal mirroring. An en passant difference can change mandatory captures. A table hit is only a proposal. The verifier takes the actual destination state and clock and checks ancestor repetition conservatively, including earlier repetitions inside the prefix.

| Frozen frontier | Positions | At most six pieces | Exact verified | Extra EP verified | Extra mirrored |
|---|---:|---:|---:|---:|---:|
| Kd8 | 1,544,889 | 0 | 65 | 15 | 0 |
| d6 | 1,157,933 | 390 | 254 | 85 | 0 |

The d6 exact lookup excluded one repeated prefix. Ten d6 alternate EP hits failed replay. The opposite local book produced no matches in either direction in the initial scan. [clock.cpp](clock.cpp) replays the journal roots containing the matching subtrees. Of the 100 alternate successes, 68 had identical halfmove clocks, 19 a higher destination clock and 13 a lower one. The existing hash already omits clocks.

## Small material on two other d6 workers

| Measurement | A | B |
|---|---:|---:|
| Paths with 2–6 men | 74,305 | 129,332 |
| Including a pawn | 74,305 | 129,332 |
| Excluded by path checks | 280 | 383 |
| Key longer than 212 characters | 28,093 | 46,849 |

A four-character move exceeds the 216-character scheduling cap at those long keys. The locally installed public table samples on A were pawnless. A had 67,941 positions under 3.g4 and 44,585 positions with PK vs pprk. B had 128,928 under 3.b3 and 53,613 with K vs prq. These material distributions explain why a pawnless table lookup alone cannot clear the queues.

On A a depth-five [boundary search](../boundary.cpp) with a forced extension and existing books produced 54 verified paths in 24.27 seconds before full opening replay, including two losses. Of those, 33 required alias remapping. The six two-man positions were PvN. [np.cpp](np.cpp) swaps colors and flips ranks to probe the [NvP study](../../../pawn/), checks the predicted distance using an independent bounded forward search, reconstructs JSON and checks the destination history. All six agreed. Distances were 16, 16, 20, 19, 16 and 15 plies. The [compressed certificates](np.tsv.gz) contain four wins and two losses. All six needed alias remapping for ingestion. A failed bounded search remains unknown.

The same search on B produced 187 source paths in 76.03 seconds, and all 187 then passed opening replay. Of these, 184 matched registered open destinations and passed a second destination replay. Two were rejected and one lacked a matching open key. The live graph confirmed all 184, including 81 remapped keys, 180 wins and four losses.

## Reproduction

From the repository root on Linux with GNU tools, place the binaries in a private working directory.

```bash
set -eo pipefail
d=bench/cluster/critical
r=$d/reuseaudit
work=$(mktemp -d)
for name in alternates clock remap frontier np; do
    g++ -O3 -std=c++20 -I. "$r/$name.cpp" -o "$work/$name"
done
g++ -O3 -std=c++20 -I. "$d/campaign/audit.cpp" -o "$work/audit"
g++ -O3 -std=c++20 -I. "$d/audit-gains.cpp" -o "$work/audit-gains"
g++ -O3 -std=c++20 -I. -DCOMPACT_REPLAY_INDEX "$d/boundary.cpp" -o "$work/boundary"
gzip -dc "$r/np.tsv.gz" | "$work/audit"
```

The remaining measurements require private graph snapshots, the correct journal for each index and the lab tables. Use a fresh directory per invocation. For existing proof queues, set lane to an absolute worker directory and scripts to the absolute reuseaudit directory.

```bash
bash "$scripts/rescue.sh" "$lane" "$work/remap" "$work/audit-gains" kd8 inbox
```

For d6, use the d6 audit binary and d6 as the lane type. For alternate EP candidates, first run `bash "$scripts/scan.sh" "$lane" "$work/alternates" d6` and supply result/proofs.tsv instead of inbox. Append --stage to the **rescue** command only when using the appropriate foreground importer. [search-stage.sh](search-stage.sh) is an optional d6 foreground wrapper for a layout whose original search points to ../lane/search. It invokes the existing stage-incoming script with --stage-only and passes through all search arguments and input. The frozen smoke test staged and imported all 15 Kd8 and 85 d6 alternate hits into isolated directories.

To compare clocks use a frozen snapshot and corresponding append-only journal.

```bash
MIRROR_TRIAL=1 SOURCE_OFFSETS=offsets "$work/alternates" index.bin certificates.tsv <todo.tsv >matches
"$work/clock" certificates.tsv all.tsv <offsets
```

For the low-material study use headerless key-tab-FEN rows with at most six men. The dedicated two-man executable takes only White pawn vs Black knight paths and the uncompressed signed table from the pawn study.

```bash
"$work/frontier" <small.tsv >eligible
"$work/boundary" "$book" "$archive" 5 <eligible >found
"$work/audit" <found
"$work/np" NvP.i16 <pvN.tsv >np.tsv
"$work/audit" <np.tsv
```
