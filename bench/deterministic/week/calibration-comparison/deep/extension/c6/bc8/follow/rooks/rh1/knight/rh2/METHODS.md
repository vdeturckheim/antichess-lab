# Reusing a partial proof without trusting its exits

The full replay commands in the [result](README.md) work without search data. This page explains the experiment behind the last nine White choices and the optional search reconstruction. A proposed move, WDL value, deferred position or failed search confers no proof. The only acceptance criterion is a complete legal strategy that passes both independent checkers from the exact opening history.

## Reproduce the inputs

Use the shell variables from [offline verification](README.md). To repeat search with your own WDL and DTZ directories, export their absolute colon-separated paths as `WDL`. The pilot build needs Rust too. The optional downloader requests about 70 MiB of [public antichess tables](https://tablebase.lichess.ovh/tables/antichess/) and checks the recorded digests. It supplies only the additional files obtained while debugging our local set. Tables are excluded from the proof archive.

```bash
p=$w/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/bin"
bash "$d/get-dtz.sh" "$t/supplement"
EXTRA_TABLES="$t/supplement/extra:$t/supplement/dtz" \
QUEEN_TABLES="$t/supplement/queen" \
bash "$d/regenerate.sh" "$t/bin" "$t/research"
```

Set `RESUME=0` to bypass the mixed search and reproduce the [cold completion](reuse.tsv) directly. This is the shorter reproduction when starting with the saved final plan. The default first generates the earlier checkpoint to expose the effect of reusing existing work. Each setting was timed once, with the resumed run first. Operating-system file caches and concurrent workloads may differ between runs.

The search uses 90 million steps for the final pass. The expected result depends on the available tables and guide version. Even one missing pruning table may change the selected strategy. For reproducible replay independent of the local table set, use the archived strategy. Setting `FRESH=1` additionally reruns the successful pilot searches and checks their concatenated proposals byte for byte. They originally ran on multiple machines with different table inventories. An intentional mismatch check stops this option if local search selects different moves.

| Input to [proposals.sh](proposals.sh) | Pilot paths | Use |
|---|---:|---|
| initial | 25,313 | Six-piece fallback on 34.h7 Ng7 |
| five | 32,060 | Replace the six-piece fallback with the five-piece pilot |
| mixed | 33,104 | Four-piece king choices, retain the five-piece h-pawn paths |
| final | 31,992 | Four-piece pilots throughout |

The [earlier pilot trials](search.tsv) report history suffixes relative to the position after 32.Rh2 gxh2. Two unsuccessful process starts on a remote worker encountered invalid table directories before search began, so only their corrected runs are recorded. [Chunks](chunks.tsv) lists the merge order for the first twelve shared entries followed by the two alternatives for 34.h7. [Four](four.tsv) gives the six larger king-reply searches. [Final](final.tsv) gives every successful input to the last pass, in order. Pilot profile, scale, piece cap and slot cap are explicit. Use `PILOT_SIDE=black`, `PILOT_PRUNE=6`, `WDL_PIECES=6`, and `PILOT_SIGN=1` when Black moves next or `-1` when White moves next. Rows ending without a proposal give no game outcome.

Each row of [passes.tsv](passes.tsv) measures one completion attempt. Initial, five and mixed exhausted their budgets. The two five-piece attempts each resumed the original prefix. The depth-14 retry added the [17 distance files](dtz.sha256). The second mixed attempt resumed its first prefix. The final run used only the first eight king branches of the depth-14 mixed prefix. It also added [queen-ending files](queen.sha256). A prefix can have zero deferred choices yet fail to traverse the whole position. The step counters on exhaustion include the first over-budget step. The last column distinguishes a prefix from a checked result.

## Diagnose expensive branches

The optional helper compiles against the pilot source and reports cumulative stream entries, deferred count and visited states after each legal opponent move. The final line can represent an incomplete branch. Diagnostics use the table labels only for categorizing unresolved choices. Repeat after regenerating the mixed input.

```bash
bash "$d/frontier.sh" "$w" "$t/bin" "$t/trace"
"$t/trace/frontier" "$(cat "$t/research/new/key")" \
    "$t/research/mixed/prefix" >"$t/holes" 2>"$t/frontier"
cmp "$t/frontier" "$d/mixed.stats"
```

The [mixed prefix](mixed.stats) had 776 unanswered Black decisions and all were under 34.Kd2. The [next pass](mixed28.stats) reached fewer positions before its cap. It retained 771 deferred decisions. We regrouped the first pass by [material](mixed.material), obtained additional distance and WDL files, and replaced all five explicit 34th-move subplans. The first 1,955,068 choices were already useful. At the boundary, reading a prefix stops at its last choice before a trailing forced or terminal state. This explains why its standalone recovery count can differ by one from a traversal continuing into the next branch.

## Extracting a solved branch from a prefix

The six [intermediate wins](small/verified.tsv) have standalone move streams. Five came from direct completion. The sixth, **33.Kc2 Ne6**, was recovered from the partial mixed run. This method saves a position-to-move dictionary from the old legal traversal, starts anew at the child history, follows all opponent replies and sets the fallback guide budget to zero. Another approach that simply slices the old stream after an earlier sibling can omit moves the old traversal had already used in transpositions.

The commands below recover the same Kc2 proof from the matching prefix of the published full result. They compare the regenerated bytes and check every intermediate stream. Extraction does not use table lookups.

```bash
bash "$d/small/extract.sh" "$w" "$t/bin" "$t/extract"
bash "$d/proposals.sh" final "$t/input"
k=$(cat "$t/input/key")
zstd -dc "$d/strategy.zst" >"$t/complete"
head -1955068 "$t/complete" >"$t/kings"
env -u WDL "$t/extract/extract" "$k" "$t/kings" "${k}c3c2g5e6" "$t/kc2"
zstd -dc "$d/small/c2.zst" |cmp - "$t/kc2/1.dag"
bash "$d/small/replay.sh" "$t/week" "$t/intermediate"
```

The [per-branch timings](small/timing.tsv) cover five individual completions and the final extraction. Values including checks are elapsed seconds for the local runs and sums of measured phases for the transferred results. The latter used a faster bitboard checker during discovery. [The six-stream replay](small/replay.time) repeats the ordinary array and bitboard checks for every archive on one CPU. The extracted branch's zero budget excludes discovery of the earlier prefix. Neither these timings nor the two sets of pilot trials should be summed as an end-to-end result for the opening.
