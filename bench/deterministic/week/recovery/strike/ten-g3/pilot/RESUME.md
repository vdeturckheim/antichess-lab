# Recovering unfinished winning strategies

The completion stage can stop on a missing table, an unhelpful move, a cycle, or the work budget. It now supports a second pass. The output of a failed pass is **only a list of move suggestions**. The final decision still requires replay starting from the entire opening history.

## Use

Build as in the [pilot guide](README.md), use a new directory at each attempt and keep the same side, full history and plan. Example with the 32...Rf7 fixture and the pinned tables in `WDL` from that guide.

```bash
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_DEFER_MISSING=1
key=$(head -1 "$p/../ne7/g6.keys")
"$t/plain/finish" "$key" "$p/example.plan" 5000 "$t/early" || test $? = 2
PILOT_RESUME_PREFIX="$t/early/prefix" \
  "$t/plain/finish" "$key" "$p/example.plan" 5000000 "$t/next"
for check in verify verifybits; do
  printf '%s\t1\n' "$key" | "$t/plain/white/$check" "$t/next" | cmp - <(head -1 "$p/sign.tsv")
done
bash "$p/test-resume.sh" "$t/plain" "$t/recovery"
```

* With the flag unset, completion still fails on the first unavailable move. Set it to visit independent siblings and mark unresolved choices with a single `?`. A completed pass with holes exits 3 and writes `unfinished`. Use `PILOT_RESUME_MOVES=/path/to/unfinished` after supplying more tables or increasing the fallback depth.
* Exceeding the step budget exits 2. With collection enabled a nonempty, successfully flushed stream becomes `prefix`. Other failures can also return 2. Check for the file. The prefix loader requires complete lines and accepts an early end of file. Never point it at a file still being written.
* Use only one resume variable. The reader retraces legal moves, enumerates **all** opposing replies in canonical order, and builds an in-memory map of proposed moves. It checks compatibility with the original plan. A newly filled hole may reach a later sibling before the original traversal did. Looking up proposals by board keeps that change from shifting the stream.
* Optional `PILOT_RESET_DEPTH` (1–99, default 99) limits the fallback search for a reset when collecting. Low values can save time and leave more holes. Repetition of an active position by a proposed quiet move or any immediate reply defers that proposal. A repeated failure may require a different strategy. No failure implies a draw.
* Only exit 0 yields a candidate `1.dag`. Both independent rule engines must still agree on the requested winner, reject cycles and check the draw limits. No table result or checkpoint is accepted as a proof.

## Measured cost

[Three runs on one GB10 CPU core](resume.tsv) used the example plan, GNU time, a release build and concurrent cluster workloads. All completed streams matched the 72,463-state example byte for byte and passed both verifiers. Times below cover completion including reading hints, excluding verification and previous attempts.

| Trial | What was available at entry | Guide steps | Median seconds |
|---|---|---:|---:|
| direct | All 39 files | 290,840 | 1.14 |
| paused | KNNvK.stbw omitted, five holes at exit | 2,199,568 | 0.40 |
| resumed | Five holes, file restored | 283,498 | 0.90 |
| interrupted | Full tables, budget of 5,000 | 5,001 | 0.01 |
| prefix | Saved early prefix | 288,372 | 1.43 |
| late | Synthetic stream missing only the final choice | 2 | 0.09 |

The synthetic late case measures the cost of rebuilding a nearly complete plan. Guide steps exclude the work of reconstructing the saved states. Recovery after an early interruption can be slower than a fresh run. The point of the feature is to retain legal decisions from long searches. Even a proposal with one hole fails the acceptance criteria. The test also rejects illegal, extra, incompatible-mode and truncated input and sends a partial stream to each verifier as a negative test.

## Repair saved decisions

Both options below require `PILOT_DEFER_MISSING=1` and a complete traversal in `PILOT_RESUME_MOVES`. Use an `unfinished` stream or an earlier `1.dag`. A truncated prefix does not record enough of the graph. The options are mutually exclusive. The original pilot choices remain fixed.

* **Replan.** Set `PILOT_REPLAN=1` to reconsider choices in the reversible part of the search above each missing decision. The [ranking code](replan.inc) uses a separate cache to estimate how quickly play can force a capture or pawn move. The optional `PILOT_REPLAN_QUIET=99` also marks long runs and permits earlier six-piece decisions on unsafe routes to change. Lower values from 1 through 98 reopen more positions.
* **Graft.** Set `PILOT_GRAFT=99` to look for better decisions among positions already present in the saved strategy. The [repair code](graft.inc) propagates the worst quiet run over opposing replies. If a run exceeds the limit, it follows long reversible paths and looks for a different winning-side move into an already enumerated safe subtree. The repair crosses an irreversible move only when the destination has no flagged descendant. It retries previously unsafe positions for up to 16 passes. The command's step argument also bounds recursive descents during grafting, separately from table completion. This bound does not limit the time spent reading and writing the graph.
* A risk flag reports the status of the proposed strategy **before** completion. A nonzero count of unresolved boards may include abandoned branches. Neither this diagnostic nor a zero exit code certifies the result. Always run both verifiers with the full opening history. Keep the original checkpoint until they agree.

With the [pilot binaries and example tables](README.md), test both the standard and compact indexing implementations on Linux with

```bash
bash "$p/test-replan.sh" "$t/plain" "$t/repair-test"
```

The test includes a file with five deferred decisions, an interrupted prefix, a missing last decision, a sound stream and an intentionally strict quiet limit. The strict limit of 69 marks a path in the example whose maximum is 71. Both verifiers still apply the normal rule. The command also checks that the two storage implementations produce identical move streams and rejects incompatible inputs.

## What failed on 2.d4

In a [recorded run](repair.txt) after 12...Kxd6, attempt 141 stopped with 92 cycles. Replanning 2,166 positions changed 130 moves in 142 and produced a complete stream. The array checker rejected it for a quiet draw risk. In 144 an earlier intervention changed 37,653 decisions and opened 328 gaps. Repairing those in 145 produced another complete stream with 14,664 flagged ancestors.

The first graft prototype in 147 changed 422 moves and left 2,519 flagged positions. Following the long quiet paths with a cache of failed bounds in 149 changed 538 moves and left 1,814 flagged positions. The root was still among them. The saved graphs are diagnostic checkpoints. No win or draw follows from these trials. The log gives the full position, selected attempt numbers, GNU time triples (seconds, peak KiB, exit), repair counters and, on successful writes, completion steps, table plans, emitted states, decisions and elapsed microseconds. It excludes unrelated trials, missing-file traces, and the private intermediate move files.

## Keep other branches when one line gets too long

In the [29.Rh7 attempt](../../../../alternatives/bc6/overlap/ne7/king/h5/kg6/rh7/), the first completion pass against 30...Kg6 stopped after 107,666,838 steps. The incomplete traversal never reached the normal checkpoint. In collection mode, set `PILOT_PATH_LIMIT=511` to defer a decision on the strategy owner's next turn at or beyond 511 plies from the job root. This handles either starting color by depth 512. The stored marker is the same question mark as for a missing table hint. Other branches can still finish.

Values from 1 through 511 are accepted with `PILOT_DEFER_MISSING=1`. A lower threshold allows a deliberately shallow first pass. Unset the limit on a subsequent pass with `PILOT_RESUME_MOVES` to try to complete the strategy. This option never relaxes the checkers' repetition or quiet-move limits. A deferred move still prevents certification.
