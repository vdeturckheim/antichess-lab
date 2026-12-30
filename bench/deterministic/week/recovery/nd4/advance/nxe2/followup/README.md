# The knight retreat after 7...Nf6

[Two White strategies against 9...Rb8](../rebut/) leave 9...Bh3 as the only unresolved move in that subline.

**6.Qxe8 remains open.** This experiment follows **1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 Nd4 5.Qxd7 Nxe2 6.Qxe8 Nxg1 7.Qxd8**. The [parent study](../) had three Black wins against White's other seventh moves and White wins against 11 possible Black replies to 7.Qxd8.

We tested every White capture after each of the remaining 12 Black choices. Across 59 resulting positions we verified 27 Black wins. **7...Nf6** covered four of five White moves, the highest proportion. On the next turn every Black continuation except a retreat to g8 has a White refutation.

| Prefix | Side with verified wins | Covered | Unresolved moves |
| --- | --- | ---: | --- |
| 7...Nf6 | Black | 4/5 | 8.Rxg1 |
| 7...Nf6 8.Rxg1 | White | 25/26 | 8...Ng8 |
| 8...Ng8 9.Qxc7 | White | 16/18 | 9...Bh3, 9...Rb8 |
| 9.Qxc7 Bh3 | Black | 2/3 | 10.gxh3 |
| 9.Qxc7 Rb8 | Black | 2/4 | 10.Qxc8, 10.Qxe7 |

The last two rows identify three especially useful probes. A White win in all three would refute 7...Nf6. A Black win after 10.gxh3 would settle 9.Qxc7 for Black via 9...Bh3. Black would still have to defeat the other White captures at move nine. All counts refer to exact prefixes. They give no estimate of time remaining.

## What worked

After 8.Rxg1 we enumerated the 107 White captures across all 26 Black moves, searched each independently and tried both winning colors on the unresolved branches. One verified White choice eliminates an entire Black continuation. The first pass eliminated 18, and the second stage raised this to 25. In particular 8...Nd5 loses to 9.cxd5.

After 8...Ng8 9.Qxc7 the first batch found White wins against 14 of 18 moves. **9...Ba6 10.Qxe7** and **9...Be6 10.Qxe7** required deeper work. We split the remaining defenses, selected a move plan from the partial trees, then expanded every endgame exit into a legal strategy. Both full histories passed the two independent DAG checkers.

| Black move | Exits with at most four pieces | Distinct states | White choices | Maximum plies | Completion seconds | Peak KiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 9...Ba6 | 170 | 2,166,944 | 1,385,231 | 172 | 42.73 | 940,096 |
| 9...Be6 | 158 | 2,823,180 | 1,800,161 | 172 | 54.07 | 1,209,664 |

The two CPU completion jobs ran concurrently. [Guide records](guide.tsv) give the UCI move, five native guide counters ending with elapsed microseconds, wall seconds, user seconds and peak resident KiB. They exclude the search for the plans and independent replay.

## Reproduce on Linux

Use the repository root and zstd. Checking the 80 ordinary proof trees and the two DAGs requires no endgame tables. The replay also regenerates the legal moves in the first three rows and checks the exact lists of remaining replies.

```bash
week=bench/deterministic/week
d=$week/recovery/nd4/advance/nxe2/followup
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white"
bash "$d/regenerate.sh" "$t/bin"
```

[signs.tsv](signs.tsv) and [dags.tsv](dags.tsv) use the winning color of the side to move. The tree regeneration uses 80 [selected searches](jobs) and checks the resulting bytes. [success.csv](success.csv) and the broader [screen.csv](screen.csv) overlap. The latter contains 285 probes keyed by [screen.jobs](screen.jobs), including both search colors. Columns and arguments follow [the earlier experiment](../). Deferred moves convey no outcome. The records cover selected rounds of search and omit other unsuccessful probes.

For optional regeneration of the two move streams from their stored plans, supply the local three- and four-piece antichess WDL and DTZ files. The [table hashes](../../../../strike/ten-g3/e5/ka5/next/tables.sha256) identify the reference set.

```bash
export WDL=/path/to/local/antichess/tables
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/regenerate.sh" "$t/bin" "$t/pilot"
```
