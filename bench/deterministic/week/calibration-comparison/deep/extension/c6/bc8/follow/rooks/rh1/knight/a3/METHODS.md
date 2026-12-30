# Salvaging a solved child when the parent times out

The solver uses proof and disproof numbers to select moves. They are estimates until the candidate graph has been extracted, completed to explicit terminals and replayed. Our test used two different ways of reaching **31.Kb4 Bc5 32.Kxc5 Kc7 33.Kb4** in the search. The difference was where the search started. All resulting moves were evaluated under the same actual history.

| Root searched | Slots | Expanded | Result of search before verification |
|---|---:|---:|---|
| 33.Kb4 | 12,500,000 | 10,945,468 | Open |
| 33.Kb4 | 67,400,000 | 57,476,834 | Open |
| 33.Kb4 | 136,000,000 | 115,849,948 | Open |
| 32.Kxc5 | 145,000,000 | 113,980,078 | Open at the root with a candidate for 33.Kb4 |

In the [trace](trace.txt), nine White replies to 32...Kc7 had proof number zero for Black. The one remaining gap was **33.h6**. The separate search of each White reply had found 33.h6 easily, using only 934,677 expansions. Its only gap was **33.Kb4**. We reran the ancestor with an optional [descendant selector](descend.inc), which recovered 4,505 proposed paths via **33...Ng5**. The trace and extraction runs have identical [search counters](pick.txt). Each cost is in the [raw data](search.tsv). Repeating the ancestor was necessary because the original run discarded its in-memory tree. An integrated search could extract solved siblings at the end of each run.

The selector starts at the ordinary root after DFPN has stopped. It follows actual searched moves and their transposition references along a requested UCI suffix. An absent or ambiguous move fails. The usual graph extractor, acyclic ranking step and proposal writer then run at that descendant. A failed extraction, a table lookup or an unchecked proposal cannot close a branch. The upstream pilot stays unchanged.

The starting budget differs between the 136M and 145M cases. Search order, thresholds and sharing across siblings may all contribute. This observation supports harvesting usable children when a solver runs out of budget. It does not establish a general advantage to searching from a more distant ancestor.

## Optional reconstruction

From repository root on Linux with C++23, Cargo, Bash and zstd. Search requires local antichess WDL and DTZ files, which are excluded. Export their absolute directories as a colon-separated `WDL` value. The [proof replay](README.md) needs no tables.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/a3
p=$w/recovery/strike/ten-g3/pilot
t=$(mktemp -d)
bash "$p/build.sh" "$t/pilot"
bash "$d/build.sh" "$w" "$t/pilot" "$t/experimental"
bash "$d/test.sh" "$t/experimental/descend" "$t/test"
bash "$d/discover.sh" "$w" "$t/pilot" "$t/experimental/descend" "$t/run"
```

The test checks an ordinary complete root, selects its first chosen move and requires identical paths. It also checks rejection of an illegal move. Setting `RECORDED=1` before the final command skips the pilot and uses the archived proposal for 33.Kb4. Table coverage and the guide version can change search and completion behavior. Rechecking an explicit certificate avoids this dependency.

The [first screen](screen.tsv) ran native `split HISTORY black CAP 14 4 1 GAPS` with table probes disabled on the 28 Black choices after 31.Kb4. The 22 White wins eliminate choices for Black. The six others are the candidates left by that screen. Under 32...Kc7 the same program at 8.2 million slots supplied four direct strategies. The remaining six used the pilot with four-piece exits, six-piece pruning, profile 13 and scale 4. [Completion](completion.tsv) includes guide-only time and total time including both checks. Timing files give wall seconds, user seconds and maximum resident KiB from a single run on a shared GB10 CPU. The puzzle took multiple trials. No timing for a join includes the original searches.
