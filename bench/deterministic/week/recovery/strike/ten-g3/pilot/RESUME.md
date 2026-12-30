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
