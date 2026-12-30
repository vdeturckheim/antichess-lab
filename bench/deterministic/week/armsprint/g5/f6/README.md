# White wins against 12...f6 after 10.Rh4

From the [position after 9...g5](../), continue **10.Rh4 gxh4 11.Bh3 Bxh3 12.Nxh3 f6**. The other moves Black can play instead of 12...f6 remain separate obligations. The result does not decide 10.Rh4.

```
8 r . . q k b . .
7 p . p . p . . .
6 . . P p . p . .
5 . . . . . . . .
4 P . . . . . . p
3 . . . . . . . N
2 . P . P P K . .
1 R N B . . . . .
  a b c d e f g h
```

The two White verifiers agree on [118,247 states, 56,150 decisions and a maximum of 88 plies](verify). Unfolding the graph would visit 1,524,341,997 nodes. A CPU pilot expanded 16,199,656 nodes and handed the finisher 12,316 histories. The plan and completion took 6.18 and 0.87 seconds. Replays of the finished graph took 0.12 and 0.03 seconds. Timing rows give elapsed seconds, user seconds, peak RSS in KiB and exit status.

For offline verification from the repository root on Linux, run

```bash
w=bench/deterministic/week
d=$w/armsprint/g5/f6
t=$(mktemp -d)
bash "$w/build.sh" "$t/tools"
bash "$w/recovery/pawn/nh4/build.sh" "$t/tools" "$t/white"
bash "$d/replay.sh" "$t/white" "$t/check"
```

For discovery, set `WDL` to the absolute table search path as in the [pilot](../../../recovery/strike/ten-g3/pilot/). Passing the pilot directory performs the search again and checks the result independently. Our repeat produced an identical graph.

```bash
PILOT_CACHE=1 bash "$w/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/replay.sh" "$t/white" "$t/again" "$t/pilot"
cmp "$t/again/1.dag" "$t/again/built/1.dag"
```
