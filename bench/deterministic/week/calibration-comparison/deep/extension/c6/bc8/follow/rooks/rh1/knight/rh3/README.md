# One shared strategy for 32.Rh3 Nxh3

**Black wins after 32.Rh3 Nxh3.** The knight capture is compulsory. The [certificate](strategy.zst) proves the result against all nine White replies, from the complete **1.c4 c6** history through [31...Ng5](../).

```text
After 32...Nxh3             After 33.Kd3 Kd7            After 33.Kc2 g2

8  . . k . . . . .          8  . . . . . . . .          8  . . k . . . . .
7  . . . . p p . .          7  . . . k p p . .          7  . . . . p p . .
6  . . . . . . . .          6  . . . . . . . .          6  . . . . . . . .
5  . . . . . . . P          5  . . . . . . . P          5  . . . . . . . P
4  . . . . . . . .          4  . . . . . . . .          4  . . . . . . . .
3  . . K . . . p n          3  . . . K . . p n          3  . . . . . . . n
2  . . . . . . . .          2  . . . . . . . .          2  . . K . . . p .
1  . . . . . . . .          1  . . . . . . . .          1  . . . . . . . .
   a b c d e f g h             a b c d e f g h             a b c d e f g h
```

## Splitting the search

Three [whole-position searches](search.tsv) exhausted their budgets without producing a complete four-piece plan. The largest used 230 million slots. A different schedule gave each White reply a separate search and reused the [existing transposition](../../../../../../../../../../bridge/transpositions/rook.sh). After **32.Kd3 Kd7 33.Rh3 Nxh3**, the board matches **32.Rh3 Nxh3 33.Kd3 Kd7**. The latter history has two extra quiet plies. The assembler reused the suggested moves and the checkers replayed the new history.

| White choice | Black reply in the plan | Source |
|---|---|---|
| Kd3 | Kd7 | 3,684 paths transferred |
| Kd4 | e5 | Eight pilot expansions |
| Kb2, Kb3, Kb4, Kc2, Kc4, Kd2, h6 | g2 | Separate pilots |

The new pilots used 92,967,095 expansions and 81.70 seconds of summed wall time, including an unsuccessful first try on Kc2. The eight successful runs contributed 13,817 paths. The [combined plan](plan.zst) puts the transferred proposal first and keeps the first suggested move when paths disagree. This resolves 14,761 conflicting occurrences for search. Only the final checks establish the result.

[Three completion passes](passes.tsv) used reset depths 6, 28 and 99. Deferred decisions changed from five to 350 as additional positions became reachable, then fell to zero. The final [verified strategy](sign) has **3,700,559 states**, 2,391,881 Black choices and maximum height 211 plies. Completion including both checks took 109.24 seconds. All measurements used one low-priority GB10 CPU thread under concurrent load. These timings exclude the prior discovery of the transposed line.

## Replay

The array and bitboard verifiers use no tables or network. The archive is 2,960,291 bytes. Replay took 25.92 seconds and 1,033,664 KiB peak RSS.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/rh3
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/replay.sh" "$t/week" "$t/replay"
```

To regenerate from the plan, supply colon-separated absolute local antichess table directories in `WDL`. Prefix the last command with `FRESH=1` to repeat the eight successful discovery runs while retaining the transferred proposal. The search uses profile 14, scale zero, four-piece exits and pruning through six pieces. Different table coverage can change the proposed paths.

```bash
p=$w/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
bash "$d/regenerate.sh" "$t/pilot" "$t/search"
```
