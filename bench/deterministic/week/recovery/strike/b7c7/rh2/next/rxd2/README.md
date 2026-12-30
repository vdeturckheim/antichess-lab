# One White strategy refutes 13...Rxd2 in two move orders

After [10...Rh2](../) these two routes transpose.

```text
11.Qxf7 Rxf2 12.Qxf8 Rxe2 13.Qxe7 Rxd2
11.Qxf8 Rxf2 12.Qxf7 Rxe2 13.Qxe7 Rxd2
```

In both, **14.Nxd2 Nxe7 15.Bg2 wins for White**. The knight must capture the queen. The other three White moves on turn 14 lost in the [first experiment](../f7/). Each [full history](manifest) passed two independent replays using the same stored White moves. Each replay covered 31,920 distinct positions, 114,427 unfolded visits and up to 68 more plies. Black has three legal choices after 13.Qxe7. This certificate covers only 13...Rxd2.

Starting after 14...Nxe7, shared DFPN found 46 trees and left three positions open at 71.3 million slots, profile 16, scale 4 and split depth 6. All three then closed at 87.5 million slots, profile 14, scale 0 and split depth 7. The [log](dfpn.log) gives the four input histories, counts and elapsed seconds on a shared GB10. The final two use different orders of the same moves. Timings exclude subsequent assembly and checks.

Build the [week tools](../../../../../../build.sh) and [White verifiers](../../../../../pawn/nh4/). From the repository root run

```sh
p=bench/deterministic/week/recovery/strike/b7c7/rh2/next/rxd2
bash "$p/replay.sh" build/cluster-bin build/white build/check-rxd2
```
