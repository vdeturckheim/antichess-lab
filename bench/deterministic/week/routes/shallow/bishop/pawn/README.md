# A failed pair of Black sacrifices on move 12

**White wins after 12...Qd7 and after 12...Kd7.** In both positions either White pawn can take first. This result excludes two alternatives to the main [12...Qh4 plan](../) under 8.gxh3. It leaves 8.gxh3, 6.a3 and the opening unresolved.

Take the [second history](../../thirteen) through 12.fxe6 and replace the final queen move. The common prefix is 1.c4 b5 2.cxb5 d6 3.Qa4 Nc6 4.bxc6 Nh6 5.Qxa7 Rxa7 6.a3 Rxa3 7.bxa3 Bh3 8.gxh3 Ng4 9.hxg4 Rg8 10.e4 f5 11.exf5 e6 12.fxe6.

| Black sacrifice | First pawn | Required recapture | Last pawn |
|---|---|---|---|
| 12...Qd7 | 13.cxd7 | Kxd7 | 14.exd7 |
| 12...Qd7 | 13.exd7 | Kxd7 | 14.cxd7 |
| 12...Kd7 | 13.cxd7 | Qxd7 | 14.exd7 |
| 12...Kd7 | 13.exd7 | Qxd7 | 14.cxd7 |

All four orders leave the same White pawn on d7. The [common strategy](d7.zst) covers all nine replies after that capture. Against 14...h5, the plan uses 15.gxh5. The moves 15...g5 and 15...g6 converge after 16.hxg6, by en passant in the first case. The claimed win uses the ordinary capture and the en passant capture as distinct legal edges in the replay.

## Offline verification

From the repository root, build the two White checkers and run the following on Linux with C++23, SQLite headers and zstd.

~~~bash
week=bench/deterministic/week
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$week/routes/shallow/bishop/pawn/replay.sh" "$t/white" "$t/check"
~~~

The replay prepends the two White choices to one shared stream and checks each original move history separately. Both independent verifiers regenerate all opponent replies and check terminal outcomes, repetitions and the quiet clock. No tablebases are required. Each of the four [full histories](verified) yields +1 for White, 693,340,126,440,044,227,757 visits counting repeated paths, 1,456,887 distinct states, 933,616 White choices and height 184 plies. The rows give the pawn move, full history, sign and those four counts. These four counts of strategy size overlap. The [common root](common.sign) has sign −1 because Black is to move. [Timings](replay.time) give wall seconds, user seconds, maximum KiB and exit status on one shared GB10 core. The [assembly record](common.time) uses the same columns with a phase label.

## Discovery

The [prefix-aware splitter](../../../merge/nf3/next/) pursued White wins at profile 13, scale 4. The 35 searches in [runs.tsv](runs.tsv) used 724,333,408 expansions and 112.68 summed search seconds. Each row gives stage, slot budget, profile, scale, extraction depth, history, expansions, slots used, extracted trees, pending histories and elapsed seconds. To repeat one row use the splitter as `split KEY white SLOTS PROFILE SCALE DEPTH PENDING`. The first stage found wins after 14...c5, ...d5, ...g5 and ...h6. Later splits also closed ...c6 and ...g6, leaving ...Be7, ...Rh8 and ...h5. Seven subtrees under those three replies reached independently verified completions via the [pilot](../../../../recovery/strike/ten-g3/pilot/).

For [terms.tsv](terms.tsv), each row gives label, history, exit material limit, slots, profile, scale, proof and disproof numbers, expansions, used slots, reuse, WDL probes, known probes, pilot wall seconds, user seconds, maximum KiB, status, completion and verification wall seconds, guide steps, distinct states, decisions and completion status. Both programs ran with `PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6`. The pilot used four-piece exits and six-piece pruning. Completion allowed 45 million steps, reset depth 14, deferred missing classes and first-choice merge priority. All seven final streams were combined with the small certificates before another pair of replays at the common root. Search and completion times depend on local table coverage. Split and pilot timings exclude control probes, graph assembly and the final root replay.
