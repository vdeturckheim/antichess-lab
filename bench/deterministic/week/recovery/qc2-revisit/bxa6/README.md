# The compulsory capture after 19...a6

In the [second Black plan](../../ten4/) against **1.c4 Nc6 2.Qc2**, the line from 16.Kxe2 goes **16...Kc6 17.dxc6 Bb7 18.cxb7 Rc8 19.bxc8=B**. Black has eight pawn moves. **19...a6 loses to 20.Bxa6**. The [certificate](white.zst) supplies a complete White strategy after that capture. The replay prepends the capture and checks the strategy again under each of the two legal pawn orders on move 14.

| Starting position | States | White choices | Maximum remaining plies |
|---|---:|---:|---:|
| [20.Bxa6](sign) | 2,624,973 | 1,699,419 | 203 |
| 19...a6 | 2,624,974 | 1,699,420 | 204 |

These results eliminate a proposed Black move. They do not decide the position after promotion. A minus sign in the first record means the side to move, Black, loses.

## Check without tables

From the repository root, build the White verifiers or reuse the binaries from the [21...a5 experiment](../).

```sh
week=bench/deterministic/week
d=$week/recovery/qc2-revisit/bxa6
t=$(mktemp -d)
bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/white" "$t/check"
```

## Discovery

The [pilot](../../strike/ten-g3/pilot/) used 14,100,000 slots, four-piece exits, profile 14 and scale 6. An earlier attempt ran out of completion steps. We retained its [plan](plan), used additional local antichess table files, and limited the fallback reset search to ten plies. The second run used 9,806,619 steps. File availability can change the proposal. With the [pilot build](../../strike/ten-g3/pilot/README.md) and six-piece support configured, the command for this pass is

```sh
key=$(cut -f1 "$d/sign")
PILOT_SIDE=white PILOT_SIGN=-1 PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=10 WDL_PIECES=6 \
    "$PILOT_BIN/finish" "$key" "$d/plan" 65000000 "$t/candidate"
```

One loaded GB10 took [60.11 s](finish.time) for that completion and [3.03 s](verify.time) plus [20.33 s](verifybits.time) for sequential verification of the leaf. The files record seconds, peak KiB and exit status. These measurements exclude plan discovery, prior failures, acquiring tables and the separate replay at 19...a6. The archive contains our moves and no third-party table files.
