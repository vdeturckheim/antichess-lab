# Three positions that could settle 3...axb6

After **1.c4 b5 2.cxb5 d6 3.b6 axb6**, White has three new targets. A verified White win at **any one** gives a winning strategy from 3...axb6. **None of the three has a verdict.** A fourth target is a verified Black win. These results leave 3...cxb6, 3.b6 and 1.c4 undecided.

## Why change move 12?

The [earlier strategy](../) needed one hard position after 16...d5. We went back to the White decisions on that route and screened 198 alternatives across 11 turns from move 4 to 17. The useful change came before the first pawn push. Play the following moves when Black follows the indicated replies.

```
1.c4 b5 2.cxb5 d6 3.b6 axb6
4.Qc2 Rxa2 5.Qxc7 Qxc7 6.Rxa2 Qxc1 7.Ra5 bxa5
8.g4 Bxg4 9.Kd1 Qxd2 10.Kxd2 Bxe2 11.Bxe2 Nc6
12.Nf3 g5 13.Nxg5 h6 14.Nxf7 Kxf7
```

The GPU screen supplied 18 of 20 replies to 12.Nf3. A CPU search proved a White win against 12...Nd4, leaving **12...g5**. There are checked White wins against 19 of 20 replies to 13.Nxg5, leaving **13...h6**. The two captures on move 14 are forced. Here and below a reply count measures local coverage. One unproved defense can defeat a proposed strategy.

```
After 14...Kxf7           After 16...axb3 or ...b3     After 16...bxc3
8 . . . . . b n r        8 . . . . . b n r            8 . . . . . b n r
7 . . . . p k . .        7 . . . . p k . .            7 . . . . p k . .
6 . . n p . . . p        6 . . n p . . . p            6 . . n p . . . p
5 p . . . . . . .        5 . . . . . . . .            5 . . . . . . . .
4 . . . . . . . .        4 . . . . . . . .            4 . . . . . . . .
3 . . . . . . . .        3 . p . . . . . .            3 . . p . . . . .
2 . P . K B P . P        2 . . . . B P . P            2 . . . . B P . P
1 . N . . . . . R        1 . N K . . . . R            1 . N . . . . . R
  a b c d e f g h          a b c d e f g h              a b c d e f g h
White to play, move 15    K on c1, d1 or e1            Black wins
```

For each king move **Kc1, Kd1 or Ke1** there are three routes to the middle diagram. Uppercase denotes White. The king is shown on c1.

| First move | Reply | Second move | Reply |
|---|---|---|---|
| 15.Kc1, Kd1 or Ke1 | a4 | 16.b3 | axb3 |
| Same king move | a4 | 16.b4 | axb3 en passant |
| 15.b4 | axb4 | 16.Kc1, Kd1 or Ke1 | b3 |

Each route has 86 or 87 legal off-route Black replies from move 4. Their union needs **180** winning trees for White. The 30 reused trees and 150 additional trees have 638,106 replay nodes in total. The new trees contribute 19,480. Both rules implementations check the set of legal moves at each decision and replay the off-route strategies from the full opening. The last capture resets the quiet clock in each case. We keep all nine histories for the final replay even when the boards coincide.

The fourth idea was **15.b4 axb4 16.Kc3 bxc3**. Black can take the non-royal king. After the forced 17.Nxc3, Black wins. The [verified strategy](counter/verify) spans 639,305 states, 394,516 choices and at most 145 plies from the position after 16...bxc3. The expanded tree would visit 11,071,477,442,689,291 nodes. We store a directed acyclic graph. This eliminates 16.Kc3 in that history only.

## Independent replay

Run on Linux with the [week build dependencies](../../build.sh), gzip and zstd. Replay needs neither a GPU nor endgame tables. All output directories must be new.

```bash
week=bench/deterministic/week
d=$week/b6/reorder
tmp=$(mktemp -d)
bash "$week/build.sh" "$tmp/tools"
bash "$d/replay.sh" "$tmp/tools" "$tmp/audit"
cat "$tmp/audit/boards"
cut -f1 "$tmp/audit/pending"
```

The two checkers must agree on every sign and count. The script checks the exact union of required keys and the Black counterexample separately. It also repeats a table-free CPU search for 12...Nd4. That search used 2,653,467 expansions in 0.275 seconds and found a 9,268-node witness. The recorded pilot used 782,094 expansions and produced a 9,750-node witness. The different budgets and methods do not establish a speedup.

To try completing the strategy, supply a TSV with exactly one pending history, a tab and its compact JSON winning tree. The script checks that history and assembles the strategy back through 3...axb6. Only successful replay by both checkers creates `verified.tsv`. An otherwise valid witness for the wrong history was rejected in testing. No complete winning input is available yet.

```bash
bash "$d/replay.sh" "$tmp/tools" "$tmp/join" candidate.tsv
```

## Repeat the searches

On each worker, build the tools above and use the [resident scout interface](../../gpu/#interface). Set `OWNER` and `RESIDENT_SLOTS` for the live service, and run one rank per worker from 0 to 3. The script repeats the three screens, follows the recorded pivot and tests choices on moves 15 and 17. It uses the direct CPU search for the Nd4 tree in the regenerated bundle. All four runs reproduced the exact set of required new keys.

```bash
bash "$d/regenerate.sh" "$tmp/tools" "$OWNER" "$RANK" "$tmp/search"
```

The Black counterexample needs the [pilot build](../../recovery/strike/ten-g3/pilot/) and local antichess tables for discovery. Set `WDL` to the colon-separated list of absolute table directories. The stored proof needs no table files. On one installation six unresolved leaves prevented completion. Repeating on the original worker reproduced the recorded verification row exactly.

```bash
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$tmp/pilot"
bash "$d/counter.sh" "$tmp/tools" "$tmp/pilot" "$tmp/counter"
```

* Each rank's `*.tsv` records scout rounds with headers. The swap files cover the original branch survey. Pivot starts at the recorded `entry`. Fork and still start at moves 15 and 17. Wall times include contention for a shared service.
* Each `*.report` row records the literal history, result from the mover's perspective, replies enumerated, wins for the next mover, losses for the next mover, and unresolved replies. A zero result means unknown. Directly solved parents can have zero replies enumerated. The choice reports start just after a White move, so a positive parent sign favors Black. These are search diagnostics. Only the separately bundled trees and graph are supplied as proofs.
* The first row of each `trial*` is the pilot diagnostic. The final row and the `*.time` files give wall seconds, user seconds, peak RSS in KiB and exit status. Counter discovery took 0.14 seconds to plan and 7.85 to complete. The two checks took 0.71 and 0.26 seconds. No elapsed time here estimates the cost to solve the opening.
