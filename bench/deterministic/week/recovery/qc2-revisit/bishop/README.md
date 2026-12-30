# White beats all four single pawn advances after 19.bxc8=B

In the [second 10.e4 line](../../ten4/), **19.bxc8=B** leaves Black four pawns on their starting squares. The two rule engines verify wins for White against each single step. This covers **four of eight moves** in each of two ways to reach the position. The double steps **19...a5, 19...c5, 19...g5 and 19...h5** are open here.

| Move | Distinct states | Maximum remaining plies | Completion seconds | Seconds to replay once with both checkers |
|---|---:|---:|---:|---:|
| [a6](../bxa6/) | 2,624,974 | 204 | See the separate 20.Bxa6 test | See the separate 20.Bxa6 test |
| [c6](c7c6/sign) | 2,101,356 | 204 | 38.36 | 18.95 |
| [g6](g7g6/sign) | 26,911 | 90 | 0.29 | 0.05 |
| [h6](h7h6/sign) | 2,552,783 | 190 | 58.74 | 19.95 |

White has a much smaller verified strategy against ...g6. This is an upper bound on strategy size. No optimality claim follows. Timing covers one prefix on a shared GB10 CPU, excluding pilot search, failed attempts and table acquisition. Each `.time` file contains elapsed seconds, peak KiB and exit status. The `stats` files report steps, plan cache entries, states, choices and internal microseconds.

## Verify the eight histories

Run both scripts. The first expands the legal Black moves and checks the three new streams from both move orders. The second checks the earlier 20.Bxa6 stream and adds the White capture for each history.

```sh
week=bench/deterministic/week
q=$week/recovery/qc2-revisit
t=$(mktemp -d)
bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$q/bishop/replay.sh" "$t/bin" "$t/white" "$t/check"
bash "$q/bxa6/replay.sh" "$t/white" "$t/capture"
```

## Discovery

We tried five-piece and then four-piece provisional exits. All three new certificates came from the four-piece trial with 32 million slots, profile 14, scale 6 and a reset search capped at ten plies. The [pilot build](../../strike/ten-g3/pilot/) uses local antichess tables as move suggestions. The exact set of available files affects discovery. Verification above uses neither the tables nor the plans.

```sh
export PILOT_SIDE=white PILOT_SIGN=1 WDL_PIECES=6 PILOT_PRUNE=6
export PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=10
for m in c7c6 g7g6 h7h6; do
    k=$(cut -f1 "$q/bishop/$m/sign")
    "$PILOT_BIN/finish" "$k" "$q/bishop/$m/plan" 22000000 "$t/$m"
done
```
