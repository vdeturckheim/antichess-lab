# Recovering parent proofs beyond the registered frontier

A private copy of worker D's 1.c4 graph gained **646 distinct parent FENs
with replayable proof trees**. Of these, 431 came from testing legal children
that had no registered vertex. Neither pass changed any of the four seed
outcomes. The result of 1.c4 remains unknown here.

This is a local recovery experiment. The input includes strategies found by
previous searches. The counts do not establish novelty or measure progress
as a fraction of the entire proof.

## Frozen comparison

The baseline had 2,365,365 paths, 1,213,735 direct proofs, 4,457 joined
proofs and 1,114,936 active positions. Only the graph, seed and packed
journal were copied. Loose proofs were excluded.

| Pass | Targets | Recovered direct outputs | Nested-only outputs | Additional parent joins | White / Black parent wins |
|---|---:|---:|---:|---:|---:|
| Previously registered positions | 1,114,936 | 3,530 | 415 | 215 | 165 / 50 |
| Previously missing children | 310,035 | 2,436 | 1,233 | 431 | 342 / 89 |

The first pass resolved 3,530 existing paths directly and 215 more by
joining proofs. The second pass added 2,436 new paths representing 1,948
additional full FENs. Of the previously registered paths it resolved 431
more through joins. This gives **4,176 newly resolved existing paths**.
The active set fell by 12,498 to 1,102,438 because some descendants were
no longer needed. A pruned descendant may still be unresolved.

The 646 parent results were distinct by full FEN across the two passes.
The earliest results were at ply 32. In the second pass 324 of 431 newly
closed parents previously had one open obligation. A single opposing loss
can also decide a node with several open obligations. A loss for the mover
still requires a winning reply for every legal move.

The passes ran sequentially on different target sets. The second pass had
access to the first pass's direct outputs. It is not a controlled comparison
of the two selectors on the same population. In particular, this experiment
does not isolate the value of adding vertices from the value of adding
proofs for them.

## Method and verification

1. Build the baseline from the frozen registration and journal using
   [the one-shot CPU builder](../perflift/README.md). A cold run checks
   all direct strategies. Only the disposable memo within this experiment
   is reused by subsequent rebuilds.
2. Intersect active FENs with unresolved status entries to obtain registered
   target paths. The [harvester](../harvest.cpp) replays the entire journal,
   including internal strategy nodes. Piece placement, side to move and
   en passant identify candidates. The harvester checks each candidate at
   the destination halfmove clock. Append the recovered strategies to the
   private journal and rebuild.
3. [Select missing children](bridges.cpp) of active parents with one to
   eight open obligations. Use the active traversal's path for each parent.
   A UCI promotion has a five-character suffix. A nonpromotion has four.
   The builder generated the child FENs using antichess legal moves.
4. Register these candidates for lookup in a temporary expanded list.
   After the second harvest, retain only rows backed by a verified proof.
   Add those rows and their certificates to the private graph and rebuild.
5. Compare previous and current status by ordered path and exact FEN.
   Reject a changed known verdict. Exclude newly added rows when counting
   previously open positions. [The assessment script](assess.sh) runs the
   [standalone verifier](../../../../tests/replay.cpp) on every recovered
   direct proof and newly joined tree. It compares outcomes and checks
   the joined node counts. This was 5,966 direct and 646 joined replays.
   The standalone executable shares the repository's CPU verifier with
   the builder. This checks the emitted artifacts independently of search,
   but does not provide a second implementation of the rules.

The original comparison ran on one low-priority CPU core with GPU search
continuing independently. The two harvests took 83.62 and 82.96 seconds.
The missing-child selection took 2.09 seconds. Cold baseline construction
took 47.53 seconds. Rebuilds took 22.32 and 19.43 seconds. Peak process
RSS was 11,308,416 KiB including mapped pages. [Stage timings](frozen/times.csv)
exclude compilation, copying, standalone checks and compression. The full
invocation took about 296 seconds. Neither search nor production scheduling
was changed by this experiment.

## Regenerate on a Linux worker

Use a consistent input directory containing `seed`, `all.tsv` and
`trees/certificates.tsv`. Allow disk space for a private journal, multiple
full graph outputs and temporary target files. Use a fresh output directory
outside the worker. GCC with C++20, libcrypto.so.3, GNU time, awk and gzip
are required. Run from the repository root.

```bash
p=bench/c4gpu/early/perfpressure
nice -n 15 taskset -c "$core" bash "$p/test-closure.sh"
MISSING_LIMIT=8 nice -n 15 taskset -c "$core" ionice -c 3 \
  bash "$p/closure.sh" "$snapshot" "$private_out"
test -f "$private_out/complete"
test -f "$private_out/missing/complete"
```

The fixture has two independent compulsory capture losses. One child
already has a graph vertex, and the other is discovered in the second pass.
The fixture verifies both parent outcomes and confirms the source files
are unchanged.

Omit `MISSING_LIMIT` to run only the registered pass. The optional limit
ranges from 1 to 32. If there are no eligible children the script reports
that fact and skips the second pass. A changing source is retried before
the script returns status 75. Discard any pass lacking its completion
marker. Regeneration on a different snapshot will produce different counts.

## Artifacts and safe reuse

Each pass emits private gzip-compressed TSV files with these layouts.

| File | Columns |
|---|---|
| `hits.tsv.gz` | Worker path, certificate JSON |
| `joins.tsv.gz` | Worker path, mover sign, full FEN, certificate JSON |
| `delta.tsv.gz` | Existing path, new sign, full FEN, direct or join, prior open count, degree, proof nodes, private file reference |

Signs are relative to the side to move. The private file reference in
`delta.tsv.gz` describes the temporary graph. Use the JSON in the other
archives for replay. The paths of second-pass child hits were absent in
the original graph. Appending those hits alone to another journal would
not reconstruct their registration.

A separate read-only check can identify paths that are still open in a
worker's latest status. It does not import or authorize any proof.

```bash
nice -n 15 taskset -c "$core" bash "$p/still-open.sh" \
  "$worker" "$private_out" "$new_private_check"
```

At one later check, 3,401 direct paths and 634 parents still matched an
open path and exact FEN. This list expires when a worker changes. For reuse,
prefer regeneration on a current private snapshot. For an archived parent
tree, require its complete FEN and registered path to match a still-open
destination. Replay its JSON independently at that destination, check the
mover sign, then rebuild in isolation and verify all joins. Every approach
history still requires clock and repetition checks. Do not overwrite a
worker's pending certificates or append to a live writer's journal.

## Recorded evidence

- [Input hashes](frozen/inputs.sha256), [compressed artifact hashes](frozen/archives.sha256)
  and [replay counters](frozen/replay.txt). Compressed hashes identify
  the original private files. Gzip timestamps may differ on regeneration.
- Registered pass [summary](frozen/summary.csv), [parent totals](frozen/parents.csv)
  and [join observations](frozen/join-stats.csv).
- Missing-child [selection buckets](frozen/missing/buckets.csv),
  [summary](frozen/missing/summary.csv), [parent totals](frozen/missing/parents.csv)
  and [join observations](frozen/missing/join-stats.csv).
- [Later eligibility counts](frozen/still-open.csv) and [status hash](frozen/status.sha256).

The multi-gigabyte source snapshot and generated proof archives are omitted
from the repository. The recorded aggregates alone are insufficient to
replay the historical results.
