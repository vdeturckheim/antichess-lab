# Continuing unresolved proof searches across GPU slices

The [four-worker production audit](PRODUCTION.md) measures duplicate requests, independently replayed targets and opening progress after rollout.

One GB10 worker spent almost half of its requests revisiting identical histories after its rolling hint file filled. This opt-in planner keeps the unresolved choices that led to each probe, plus a longer record of unsuccessful probes across transpositions. It preserves the existing move generator, legal-child checks, proof book and independent replay.

## Evidence for a longer memory

We read the [twenty sealed slices](analysis.csv) numbered 2 through 21 of one worker's 1.c4 b5 2.cxb5 d6 search. The two assigned White moves were 3.Qa4 and 3.b4. The existing planner carries 360,000 recent unknown scores on paths of at most 117 characters. A typical slice issued 38,912 queries.

| Slice | Queries | Exact histories seen earlier | Boards seen in earlier slices | Internal closures at path length ≤33 |
|---|---:|---:|---:|---:|
| 15 | 38,912 | 2,980 | 9,623 | 0 |
| 16 | 38,912 | 4,638 | 10,864 | 0 |
| 17 | 38,912 | 20,904 | 24,675 | 0 |
| 18 | 38,912 | 19,785 | 24,047 | 0 |
| 19 | 38,912 | 17,782 | 22,186 | 0 |
| 20 | 38,912 | 19,960 | 23,806 | 0 |
| 21 | 38,912 | 18,622 | 22,951 | 0 |

In slices 17–21, 97,053 of 194,560 queries repeated an exact history. A board comparison uses piece placement, side to move and en passant. This comparison ignores clocks and repetition history and is suitable for scheduling only. In slice 17, another 161 queries repeated a board within the same slice.

A retrospective filter would have redirected 88,606 requests whose positions were already offered an equal or higher maximum budget. Escalation is selective, so some previous attempts stopped below the ceiling. Those probes accounted for 1.145 billion of 2.882 billion expansions. **86 returned a checked answer.** Continuing deeper in their trees could miss those answers. These are historical counts on the original schedule. They cannot predict what a different schedule would solve. The filter keeps higher-budget retries eligible. In the CSV, `deferred` uses prior budget ceilings and `cheaper` requires that a previous probe actually reached at least the new ceiling. `repeat_any` includes earlier records from the same archive. `prior_position` only checks earlier slices.

## Paired GPU pilot

We ran three consecutive 20-batch sessions on the existing resident worker. Each used 256 tasks per batch, counter128 and 32,000 slots per task. A common warm-up created a local proof book and rolling hints. Both measured arms started from copies of those same files with identical random seed and mode. Only the second arm loaded the warm-up's continuation database. The historical preload described below was excluded.

| [Measured arm](paired.csv) | Requests | Distinct boards | Checked leaves | Confirmed internal parents | GPU service |
|---|---:|---:|---:|---:|---:|
| Restart | 5,120 | 5,003 | 1,565 | 18 | 557.1 ms |
| Resume | 5,120 | 5,120 | 1,749 | 22 | 542.4 ms |

Resume restored 4,703 of 11,817 prior expanded histories and redirected 462 probes. The measured arms shared 11 confirmed parents. Each arm had six additional internal claims whose supporting leaves were unavailable for reconstruction. Neither closed a shallow gate. These results concern intermediate subtrees, and **1.c4 remains open**.

Elapsed times were 9.25 and 5.51 seconds through the planner epoch. The blocking GPU client accounted for 5.35 and 1.66 seconds, respectively. The first restart request alone waited almost four seconds. Separate parent reconstruction happened after the epoch timer. One pair on a shared worker cannot establish a wall-time speedup. The 31 distinct confirmed parents across all three sessions are stored in [a compact proof book](parents.tsv.gz), with [signed membership by arm](membership.tsv). Full-prefix array and bitboard checks replayed 4,674 nodes in that union.

## Scheduler behavior

- At clean exit the planner records up to 100,000 visited, unresolved internal nodes with their exact histories, aggregate proof and disproof costs and visits. It halves the carried visit count. Legal children are generated lazily on the next run. Each new attempt checks the current proof library before reusing a miss.
- The dedicated SQLite database also records unresolved board estimates, actual probe cap and maximum offered cap. When a board returns under the same or smaller ceiling, the planner transfers the estimate and descends legally instead of immediately launching a repeated probe. A higher ceiling can retry. Other policies at the same ceiling can occasionally discover a missed result, a known cost of this rule.
- The database contains no proof status, legal-child lists or completed answers. Neither a cache hit nor a budget limit licenses dropping a legal reply. Device search allocations start fresh. The continuation applies to the host scheduler. A failed session rolls back its private transaction. On-disk board estimates persist across slices and need disk monitoring.

## Reproduction and integration

On Linux, run the commands below from the repository root. Set `W` to the directory of compiled week programs. Use a fresh `D` and an installed SQLite development header or set `SQLITE_INCLUDE`. The builder instruments a private copy of the current planner and requires each integration point to occur exactly once. The test needs no GPU.

```bash
p=$PWD/bench/deterministic/week/resume
D=$(mktemp -d)
bash "$p/build.sh" "$D/bin"
bash "$p/test.sh" "$W"
```

For deployment, stage the new `tree` in a separate build directory alongside the other week executables. Export an absolute `RESUME_DB` filename in a private worker directory before starting the coordinator. Use one writer per worker and a different filename from the proof library. Leave the variable unset to retain stock behavior. Stop a session before copying its database. The worker should use an active resident GPU service and the standard slice budgets.

The optional preload reads sealed worker archives. On this sample it reduced 589,568 unknown reports to 359,161 board estimates in a 22 MiB SQLite file. Use short windows to bound memory during the overlap audit.

```bash
bash "$p/extract.sh" "$WORKER" 2 21 "$D/history"
"$D/bin/preload" "$D/continuation.db" <"$D/history/preload"
```

The private worker archives and endgame index are excluded. For the pilot, freeze copies of `seed`, `index`, `hints` and `rolling` into `SNAPSHOT`. We built an initial standalone `pool.db` from independently verified intermediate books in slices 5–18. Omit any optional `preload` file to reproduce the warm-up-only comparison. Use a socket owner directory with the matching arena. The summary rechecks every directly returned GPU witness and the reconstructed parents.

```bash
ln -s "$W/scout" "$D/bin/scout"
nice -n12 bash "$p/paired.sh" "$D/bin" "$OWNER" "$W" "$SNAPSHOT" "$D/pair"
bash "$p/summarize.sh" "$D/pair" "$W" "$D/report"
```
