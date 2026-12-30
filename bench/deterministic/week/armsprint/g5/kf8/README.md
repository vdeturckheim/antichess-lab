# White wins after 19.Rxb1 Kf8

In the [12...Rc8 study](../rc8/) after 14.Ke3 or 14.Ke1, the moves 14...Qxd2 15.Kxd2 Rd8 16.Kd1 Rxd1 17.Bxg5 Rxb1 18.Bxe7 Kxe7 19.Rxb1 Kf8 lead to **20.Rd1**. White has a finite win against all eight legal Black moves. This package covers one of Black's eleven choices on move 19.

| Black reply | Verified White choice |
|---|---|
| 20...Ke7, 20...Ke8 | 21.Rd7 |
| 20...f5, 20...f6, 20...Kg7, 20...Kg8 | 21.e4 |
| 20...a5 | 21.Rb1 |
| 20...a6 | 21.Nf3 |

[Both histories](white.sign) yield 8,175,145 distinct states, 5,042,155 White decisions and at most 190 more plies. The two independent verifiers start from the initial position on each history. They require no network, GPU or tablebase.

```bash
week=bench/deterministic/week
d=$week/armsprint/g5/kf8
t=$(mktemp -d)
bash "$week/build.sh" "$t/week"
bash "$week/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$week/bridge/forward/build.sh" "$t/fast"
export WHITE_BITS="$t/fast/verifybits"
bash "$d/replay.sh" "$t/white" "$t/kf8"
```

Supply `"$t/kf8/manifest" "$t/kf8/streams"` as an additional pair to [the parent join](../rc8/assemble.sh). [Replay time](replay.time) records elapsed seconds, user seconds, peak KiB and exit status for both histories together.

## How the two king moves fell

[Search log](search.tsv) records native CPU pilots at profile 13, scale 4 with proposed exits at four men and pruning at six. The draft combines 58,192 paths. The labels below identify rows of that log.

* `kf8` and `mates` target Black's 20th moves. `again/ra8` transfers 19...a6 20.Rd1 Kf8 to 19...Kf8 20.Rd1 a6.
* `close/kg7` transfers 19...Kf6 20.Rd1 Kg7 21.e4 to the Kf8 order.
* `close/g8` reached the 96-million-slot limit after 20...Kg8 21.e4. Splitting the eight replies into independent searches (`s8`) produced eight proposals, the largest using 45,526,389 slots. The split cost more total expansions than the failed run. No budget exhaustion counts as a draw.

## What reusing a verified stream saved

The [a6 continuation](../rc8/extra/) supplies 3,150,665 additional move hints. A matching board suggests a move. It never certifies a result. Completion traverses the new root and the verifiers independently enforce legal moves and termination on the new histories.

[One paired run](comparison.tsv) used the same native binary, draft and table set with a depth of 32 and first-choice merging. The runs overlapped with other jobs. The figures exclude the earlier discovery of the donor and the draft, and include replay at 14.Ke3 only.

| Completion | Steps | Finish (s) | Both checks (s) | Finish peak KiB |
|---|---:|---:|---:|---:|
| Control | 25,319,278 | 94.91 | 13.05 | 1,247,872 |
| With donor | 12,699,317 | 37.47 | 15.23 | 886,656 |

For this case, reusing the earlier stream roughly halved the work even though the new verified strategy had only 131 fewer states. Absolute timing varies with cache and background activity.

To repeat the optional completion experiment, set `WDL` to colon-separated directories of local antichess tables. Availability of WDL and DTZ classes can affect completion and output size. The archived [draft](draft.zst) is untrusted input. The script checks each newly generated certificate with both engines.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
for mode in control donor; do
  bash "$d/finish.sh" "$mode" "$t/pilot" "$t/white" "$t/$mode"
done
```
