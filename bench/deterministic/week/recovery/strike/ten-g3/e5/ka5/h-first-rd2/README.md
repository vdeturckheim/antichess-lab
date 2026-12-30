# The bishop returns to d2

After **20...h6 21.gxh6 gxh6 22.Bxh6 Rd2**, White wins with **23.Bxd2**. Both checkers independently accepted this strategy from the [full opening prefix](manifest). It accounts for all sixteen Black replies to 23.Bxd2. This archive covers the h6 history only. The h5 en passant and transposed histories require their own replays.

## Reusing earlier work

The [rook-first strategy](../next/) and this one can reach the same board after **24...exf4**.

| First Black move | Continuation |
|---|---|
| 20...Rd2 | 21.Bxd2 h6 22.gxh6 gxh6 23.Bxh6 Nf4 24.Bxf4 exf4 |
| 20...h6 | 21.gxh6 gxh6 22.Bxh6 Rd2 23.Bxd2 Nf4 24.Bxf4 exf4 |

This let us reuse White actions after the bishop disappeared. We combined them with new searches by position using the [donor selector](../nf4-study/rooks/deriveall.cpp). The final stream had to pass both replays with the second history.

The difficult reply was **23...Ne7**. In one branch White plays **24.c5 Nf5 25.exf5 Re8 26.Bf4 exf4 27.Ne2 Rxe2 28.Rxe2**. The next choice depends on when Black pushes the f-pawn.

* After **28...f3**, White chooses **29.Kb5**. Black must capture with 29...fxe2, and White continues 30.Kc4.
* After **28...c6 29.Kc4 f3**, White chooses **30.Rg1**.

[Probe measurements](probes.tsv) record both local searches. The suffixes use UCI from immediately after 28.Rxe2. Each native DFPN run used a shared table of 74.6 million slots, profile 16, scale 4 and a two-ply split. Run p2O tried all 29 White moves after 28...f3 at 3.76 million slots each. Run p4O tested five alternatives after the intervening ...c6 and Kc4 at 18.7 million slots each. These were discovery searches. Only the explicit move stream is certified.

## Independent verification

The [accepted stream](sign.tsv) contains 3,699,983 White decisions across 5,840,255 states, with a longest continuation of 190 plies. The [timings](stats.tsv) are for one Linux GB10 host. Completing the selected plan took 86.55 seconds. Array replay took 5.87 seconds and bitboard replay took 34.14 seconds. These times exclude earlier searches and compilation.

From a Linux checkout with Bash and Zstandard, replay without any tablebase.

```sh
week=bench/deterministic/week
d=$week/recovery/strike/ten-g3/e5/ka5/h-first-rd2
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/white"
```

## Optional regeneration

The archived plan contains 8,966 White choices before table-guided completion. The selector left 209 three-piece and 1,214 four-piece endings. With compatible local antichess WDL and DTZ files matching the [earlier inventory](../next/tables.sha256), the following commands regenerate the remaining moves and compare the result with the archived stream.

```sh
export WDL=/path/to/local/tables
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/regenerate.sh" "$t/pilot"
```
