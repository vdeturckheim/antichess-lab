# Moving five-piece exits to four pieces

**Search diagnostic only.** The [input](fixture.zst) contains 9,110 proposed paths after 19.Rxb1 Kf6 20.Rd1 Kg6 21.Rd8 Kg7 22.Rd3 in the [Rc8 study](../rc8/). A table probe can suggest how to end a search early. A finite win still needs every path completed and independently checked. This experiment does not establish a result at 22.Rd3.

## What changed

Each process keeps the Rust table readers open while trying many small native proof searches. Each new root starts with a fresh 65,536-entry transposition table. The extractor buffers each local draft until it can traverse the proposed strategy. Failed roots are retried at a higher budget.

The script replays the input keys and selects the 5,268 five-piece histories. Grouping by board, turn and en passant square leaves **4,430** candidates. Sharing ignores the quiet clock and earlier visits only for choosing search hints. Those differences must be checked again during proof replay. A pilot can also emit paths to previously seen states. Counts below refer to search inputs and never imply disjoint proof nodes.

| Slots per root | Profile / scale | Inputs | Local proposals | Still open |
|---:|---:|---:|---:|---:|
| 156,000 | 13 / 4 | 4,430 | 4,396 | 34 |
| 4,840,000 | 13 / 4 | 34 | 28 | 6 |
| 16,900,000 | 14 / 0 | 6 | 3 | 3 |

[All rounds](rounds.tsv) took [37.15 seconds](run.time) on four low-priority ARM CPU workers sharing one machine. Peak RSS of the largest process was 668,608 KiB. GNU time columns are elapsed seconds, user seconds, peak KiB and exit status. The output grew to 441,356 paths. Whether this reduces total time to a verified proof remains open.

## Reconsidering a promotion

Each [remaining input](remaining.keys) exhausted an additional [23.9 million slots](direct.tsv) with profile 13, scale 4 in the ordinary pilot. We returned to the position **before the last White promotion** in that history. The search could now delay the promotion, change the piece or keep it and adjust a later decision. All three [earlier positions](promotions.keys) produced four-piece proposals, in 4,074, 202,274 and 10,203 expansions respectively. See [rollback measurements](rollback.tsv). The first search replaced b8=Q with f6. The second chose a5 in place of d8=Q.

An [early completion attempt](attempt.log) used the 4,424-proposal draft after round two, first-choice merging, reset depth 32 and the [Kf8 stream](../kf8/) as a donor. It stopped at 103 million guide steps with 38 deferred choices. This left a prefix only. The later three rollback proposals are separate experiments. Any combined draft needs a fresh completion and two independent checks for conflicting choices, repetitions and the quiet clock.

## Repeat on Linux

Use Bash, GNU coreutils, GNU time, zstd and the week build dependencies. Set `WDL` to colon-separated absolute directories of local antichess tables. Table coverage affects the results. No table files are included.

```bash
week=bench/deterministic/week
d=$week/armsprint/g5/exits
t=$(mktemp -d)
bash "$week/build.sh" "$t/w"
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/p"
bash "$d/build.sh" "$t/p" "$t/bin"
zstd -qdc "$d/fixture.zst" >"$t/five.plan"
export PILOT_SIDE=white PILOT_PRUNE=6 WDL_PIECES=6
JOBS=4 bash "$d/run.sh" "$t/bin" "$t/w" "$t/five.plan" "$t/run"
bash "$d/rollback.sh" "$t/p" "$t/run" "$t/back"
```

The run directory contains `extended.plan`, `gaps`, `counts.tsv` and per-process timings and logs. The rollback directory contains candidate paths only for successful prefixes. The scripts return successfully with unresolved inputs. Inspect both count files.

To regenerate the starting proposal instead of using the archived fixture, start with the same pilot build and environment.

```bash
PILOT_SIGN=-1 "$t/p/pilot" "$(cat "$d/key")" 5 43800000 13 4 >"$t/regenerated.plan"
```

The recorded fixture has uncompressed SHA-256 `5e740fb9aa9bb3fd2194c05f7cff5ae74565e05d9780a11ab35fed893a8f1a96`.
