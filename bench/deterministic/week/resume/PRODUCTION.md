# What continued GPU search changed in production

The scheduler eliminated duplicate requests for a board within each sampled continuation slice. It did not establish faster progress up the opening tree. Across 13 matched pairs, neither arm added a resolved immediate reply at the opening search roots.

## Observations

We sampled four GB10 workers at staggered times. The [raw counts](production.csv) cover slices 12–30 per worker. In the target window 22–30 we saw 20 sealed slices, two in progress and 14 absent. An absent slice had no directory at collection time. None of these 16 observations contribute work, successes or failures to the comparison.

For each sealed continuation slice we chose the nearest **earlier** sealed control with the same worker, search scope, width, scout policy and budget ladder. This gave 13 opening pairs with 13 different controls. The fourteenth continuation slice used interior seeds for the first time. The default comparison excludes it for lack of a matched control.

| Opening sample | Control | Resume |
|---|---:|---:|
| Requested positions | 564,224 | 583,680 |
| Repeated within slice, by board | 6.11% | 0.00% |
| Seen in an earlier slice, by board | 21.28% | 13.66% |
| Seen in an earlier slice, by exact path | 2.05% | 3.92% |
| First-seen boards per second of measured rounds | 719.23 | 793.33 |
| Checked direct results per request | 11.51% | 20.23% |
| Internal status changes per 10,000 requests | 57.78 | 58.71 |
| Internal changes at path length ≤33 | 2 | 1 |
| Replayed targets first seen on that worker | 762 | 739 |
| First-seen replayed targets per 10,000 requests | 13.51 | 12.66 |
| First-seen replayed targets per second of measured rounds | 1.29 | 1.16 |
| Newly signed immediate replies | 0 | 0 |
| Measured round seconds, summed | 590.19 | 635.26 |
| Device service seconds, summed | 254.05 | 240.96 |
| Largest reported tree, nodes | 1,176,780 | 1,593,184 |
| Sealed archive footprint, MiB | 85.17 | 109.40 |

Matching on search mode as well retains just nine pairs and pulls controls from much earlier slices. The direct-result rate changes to 19.96% versus 19.70%, and the replay rate to 1.43 versus 1.23 targets per measured second. Changing search mode, evolving proof books, different numbers of batches and longer prior histories for later slices all confound the comparison. Replay is also capped at 64 optional targets per opening slice. A cap compresses the differences and can penalize longer slices. These are observational rates. They do not determine time to a completed proof.

Worker D's separate **interior** slice 25 yielded 212 replayed targets. Newly signed immediate replies under those seeds numbered 19. One reply was already signed on entry. All four interior roots remained unresolved. None of the counts gives a percentage of 1.c4 proved.

## Follow-up on worker C

After the sample closed, [slice 29](followup.csv) refuted **4.f3** in **1.c4 b5 2.cxb5 d6 3.b4 e6**. Black plays **4...Nc6**, forcing **5.bxc6**. The index previously signed 13 of 29 Black options after 4.f3 as wins for White. Under 3...e6 the number of refuted White moves rose from 11 to **12 of 22**. The remaining ten were unresolved at that point.

The crucial witness came from **3.b4 Nc6 4.bxc6 e6 5.f3**. The preceding CPU repair trace records 12,980,988 expansions, one retained proof and zero pending cuts there. Both move orders reach exactly the same position. The stored 30,846-node strategy matched the embedded subtree byte for byte and passed both full-prefix replayers on each history. The [reconstructed proof](../routes/b4-e6-f3.tsv.gz) adds two nodes. Its 2,538 terminal paths extend 30–36 plies from 4.f3, with a maximum quiet clock of three.

The planner propagated the result in its first 580 ms round without requesting that branch from the GPU. The slice marked the parent book verified 29.84 s after startup. Both timings exclude the preceding CPU work. This demonstrates proof reuse across move orders. It cannot establish a CUDA speedup.

Slices 30 and 31 then switched to five interior seeds. They added 42 and two newly signed immediate replies respectively, leaving all five roots open. The follow-up CSV uses a fresh history window starting at 29.

## What the counters mean

* The collector verifies both checksum manifests for each sealed slice. It replays the archived parent book through both independent rule implementations and checks the target signs against the archive. Direct results are counted from the production scout's checked output and cross-checked against the epoch totals. The collector does not replay every direct leaf again.
* `first_parent` counts exact target histories first confirmed on a worker since the lower extraction bound, including required claims. A target can occur on more than one worker. `internal` and `shallow` describe planner changes before reconstruction. `new_reply` compares the opening or interior reply states at the beginning and end of the slice.
* `fresh_boards` counts each piece placement, side to move and en passant square once per worker in the extraction range. This key deliberately omits clocks and repetitions. It serves only to measure exploration. `repeat_board` and `repeat_path` count requests seen in earlier slices of the same worker. Within-slice duplicates can overlap with those categories.
* `round_us` includes planning, client calls, applying results and chunk archival. Final parent reconstruction and setup run outside that clock. `client_us` includes queueing, while `service_ms` sums device service. Elapsed campaign time differs from all three.
* Each slice's `bytes` comes from GNU `du -sb` after sealing. SQLite files and scratch space lie outside that footprint. The continuation DB has one writer per worker and search scope. Concurrent independent lanes need separate files.

## Reproduce

From this directory the summary uses only the anonymized CSV. Pair listings go to stderr. Exit status 2 means there were no matched pairs.

```bash
export LC_ALL=C
awk -F, -v pairs=1 -f compare.awk production.csv
awk -F, -v same_mode=1 -f compare.awk production.csv
awk -F, -v lane=opening -v lo=22 -v hi=30 -f compare.awk production.csv
```

For a new sample, run the following command once in each Linux worker directory. Use a distinct anonymous label and a private output path for each worker. Supply a compiled week binary directory containing `check` and `bits`. The collector reads existing archives, uses no CUDA service or database and requires GNU tar, SHA-256 utilities and Zstandard. It keeps the history in memory, so choose a short range. Replace a prior CSV only upon success.

```bash
nice -n 15 bash "$P/production.sh" "$LABEL" 12 30 "$BIN" >"$OUT/$LABEL.tmp" &&
  mv "$OUT/$LABEL.tmp" "$OUT/$LABEL.csv"
# After collecting all four files
awk 'FNR>1 || NR==1' "$OUT"/{A,B,C,D}.csv >"$OUT/combined.csv"
LC_ALL=C awk -F, -f "$P/compare.awk" "$OUT/combined.csv"
```

Changing the lower extraction bound changes the history used to identify repeats. A new collection may include slices that were incomplete here. A resumed slice is identified by its `CONTINUATION` marker. Keep that marker with any cold archive. This sample does not redistribute production proofs or search journals.
