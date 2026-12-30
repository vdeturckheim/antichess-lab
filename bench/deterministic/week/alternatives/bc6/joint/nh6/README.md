# The 8...Nh6 reply falls to 9.g4

White wins after **1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7
5.Rxa2 Rxa2 6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 Nh6**. This adds one
reply to the [earlier 8...c6 result](../README.md), giving 14 of 16
Black replies after 8.Kxd2. **8...b5 and 8...c5 remain open in this
analysis**. The certificate makes no claim about 7.e3, 2.b4 or 1.c4.

The critical line starts with **9.g4 Nxg4 10.Bd3 Nxe3 11.Bxh7 Rxh7
12.Kxe3 Rxh2 13.Rxh2 b5 14.cxb5 Ba6 15.bxa6 f5 16.Ne2 f4**.
Every other legal Black response to these White choices also needs a
win. For example, after 16.Ne2 the other twelve replies each take
at most 22 tree visits. The last reply, 16...f4, requires an enormous
tree under the chosen strategy.

| Root of the checked strategy | Distinct states | White choices | Height in plies | Unfolded visits |
|---|---:|---:|---:|---:|
| 16...f4 | 9,342,040 | 5,768,697 | 198 | 709,886,339,581,930,890,868 |
| 8...Nh6 | 9,954,821 | 6,081,580 | 214 | 749,499,657,458,072,728,295 |

Unfolded visits count each repeated use of a shared subtree. They
measure how large the strategy would be if copied into a tree. The
engine searches and checks a directed acyclic graph instead. The
proof does not establish a minimum tree size or shortest win.

## Replay from the opening

On Linux with Bash, zstd and the [week build](../../../../build.sh)
dependencies, run from the repository root.

```bash
week=bench/deterministic/week
d=$week/alternatives/bc6/joint/nh6
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/audit"
```

The script checks the 39 small [trees](trees.tsv) with the array and
bitboard engines. It joins those trees, ten [supplementary DAGs](cuts.tsv)
and the [16...f4 DAG](white16.zst) under the exact opening prefix. It
requires zero gaps, checks the joined parent and all eleven source
DAGs independently with both engines, and compares [results](results.tsv).
Neither checker uses the original search, a GPU or any tablebase. A
test on a loaded GB10 with prebuilt White checkers took 156.30 seconds
including source replay and peaked at 3,018,560 KiB, as recorded in
[replay.time](replay.time).

The output `$t/audit/merged/manifest` and `$t/audit/merged` can be
passed together to the White joiner at a shallower parent. Feed the
manifest unchanged. It binds the proof to the entire UCI move history.
Signs are relative to the side to move. DAG rows continue with visits,
distinct states, choices and height. Tree rows end after visits.

## Discovery records

The [knight experiment](../knight-plan/) covers the main 16...f4
strategy. Shared GPU screening supplied the 39 small trees, stored
directly for replay. The remaining ten pilots used four-piece exits,
six-piece pruning, profile 14 and scale 6. [pilots.tsv](pilots.tsv)
records cut number, key and slot cap, then proof and disproof numbers,
expansions, occupied slots, reuses, WDL probes and hits, provisional
states and choices, search microseconds, then guide steps, plan size,
completed states, choices and completion microseconds. On cut five
completion resumed from a prefix after a budget of 5,200,000 steps.
The last five columns there refer to the resumed run.

For the ten pilots, use a single directory containing the local tables
identified in [tables.sha256](tables.sha256). The rebuild script checks
hashes before starting and re-creates the search's table inventory.
Two additional tables became available for the tenth pilot. The script
keeps them out of earlier searches because even a correct new hint can
change which strategy is discovered. No table files are redistributed.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
WDL=/path/to/tables bash "$d/rebuild.sh" "$t/pilot" "$t/new"
```
