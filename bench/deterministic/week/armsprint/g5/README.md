# Can Black force a win with 9...g5?

**Two White moves survive the current search.** In the [3.a4 Nc6 route](../nh6/), White has 28 replies to 9...g5. Both verifiers found Black wins against 26. The two remaining White moves are **10.Bh3** and **10.Rh4**. Neither has a verdict.

```
1.c4 b5 2.cxb5 d6 3.a4 Nc6 4.bxc6 Nh6 5.g4 Nxg4
6.Qc2 Nxf2 7.Qxh7 Rxh7 8.Kxf2 Rxh2 9.Rxh2 g5

White to move
8  r . b q k b . .
7  p . p . p p . .
6  . . P p . . . .
5  . . . . . . p .
4  P . . . . . . .
3  . . . . . . . .
2  . P . P P K . R
1  R N B . . B N .
   a b c d e f g h
```

Four moves resisted the initial CUDA searches. Each forces a single capture by Black. Covering the remaining White replies to that capture lets us test whether a strategy actually works one move earlier.

| White move | Forced Black reply | Checked Black wins on move 11 | Missing White move |
|---|---|---:|---|
| 10.Bh3 | Bxh3 | 1 / 2 | 11.Rxh3 |
| 10.Nh3 | Bxh3 | 2 / 2 | None |
| 10.Rh4 | gxh4 | 19 / 20 | 11.Bh3 |
| 10.Rh6 | Bxh6 | 20 / 20 | None |

After **10.Nh3 Bxh3 11.Rxh3**, a CPU plan and the resulting endgame continuations yielded 34,105 distinct states. Reattaching 11.Bxh3 and the forced capture gives a verified Black win after 10.Nh3 with 34,128 states. The same rook capture after **10.Bh3 Bxh3** leaves a different White piece on the board. Reusing the first verdict there would be unsound.

After **10.Rh4 gxh4 11.Kg3**, the proof graph has 1,447,684 states and 898,780 Black decisions, representing 6,656,383,391,006,341,265 node visits when unfolded. Its recorded plan, completion and two checks took 0.23, 16.02, 1.39 and 0.39 seconds on one worker. These numbers exclude unsuccessful searches. A shorter search plan need not yield a smaller proof.

A Black win in **both** remaining histories at move 11 would give a win against 3.a4 when combined with the 41 earlier siblings. A White win in **either** would defeat 9...g5 on this line. The route as a whole remains open. There is no conclusion for 1.c4.

## Replay without tablebases

From the repository root on Linux, use the [week toolchain](../../build.sh), Bash, zstd and new directories.

```bash
week=bench/deterministic/week
d=$week/armsprint/g5
tmp=$(mktemp -d)
bash "$week/build.sh" "$tmp/week"
bash "$d/replay.sh" "$tmp/week" "$tmp/test"
cat "$tmp/test/missing"
```

The verifier rebuilds all 28 legal tenth moves and the 44 eleventh moves in the table. It checks 128 JSON proofs from the four scouting layers. The 67 at the fourth layer are **White wins** and are excluded from the Black strategy. Independently verified Black graphs supply six further continuations. Only the two replays of each rebuilt history count toward [coverage](expected). The 26 and 42 wins overlap by construction. The earlier route, the position after 9...g5 and both unsolved pairs appear in `missing`.

For further work the optional arguments are pairs of a manifest and a directory with numbered Black proof graphs. Each manifest row has a literal history and the availability flag 1, tab-separated. The first row addresses `1.dag`. The script requires every previously covered case to stay covered and prints a 3.a4 win only on successful verification of that actual history by both checkers.

## Repeating the searches

Use a live [CUDA service](../../gpu/#interface) with `OWNER` and `RESIDENT_SLOTS` set for that service. The repeated scout run recovered all 128 recorded keys. The four `round*.tsv` files give the original round budgets, expansion counts and shared-service wall times. The checks on the stored trees are independent of CUDA scheduling.

```bash
bash "$d/scout.sh" "$tmp/week" "$OWNER" "$tmp/scout"
cat "$tmp/scout/changed"
```

Use the [pilot](../../recovery/strike/ten-g3/pilot/) for the six additional positions. Set `WDL` to the colon-separated absolute paths of the local antichess table directories. The first command builds with the file cache. The example repeats the 10.Nh3 continuation. Its two replays reproduced the original counts. [Budgets](budgets.tsv) gives the six successful settings. The leaf names encode the suffix after 9.Rxh2, winning color, search profile and table threshold. Different installations can produce different search plans or no plan.

```bash
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$tmp/pilot"
bash "$d/search.sh" "$tmp/week" "$tmp/pilot" g7g5g1h3c8h3h2h3.black.16.5 "$tmp/knight"
```

The leaf directories contain the compressed graph, pilot diagnostics, completion statistics and the agreed verification row. The fields of each `*.time` are elapsed seconds, user seconds, peak RSS in KiB and exit status. The output of each graph check gives the history, result for the player to move, unfolded visits, states, decisions and longest continuation in plies.
