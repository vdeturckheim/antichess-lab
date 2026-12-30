# 11.Qxf7 Rxf2 leaves one candidate for White

Follow the [10...Rh2 line](../) but play **11.Qxf7 Rxf2**. White has four captures. Black wins after 12.Qxe7 or 12.Qxf2 and can avoid defeat after 12.Qxg8. **Only 12.Qxf8 is still a candidate for a forced White win** in this experiment.

The [opposite-bishop argument](../material/) works again. The checker follows this spine from the original game, including all legal White deviations.

```text
11.Qxf7 Rxf2 12.Qxg8 Rxe2 13.Qxf8 Rxd2 14.Qxe7 Rxb2
15.Qxc7 Rxb1 16.Rxb1 g4 17.Qxa7 g3
```

Here the White queen reaches e7 instead of f7 on move 14, so **15.Qxg5** is an extra legal option. A seven-node Black strategy covers it. After 15.Qxc7 the piece placement matches the [earlier line](../material/). The two original histories still need separate checks. Both verifiers accept the ten [side proofs](cut.tsv), 253 Black terminals and 43 opposite-bishop leaves. They reject using these same histories for the other move order starting with 11.Qxf8.

The [other eight wins](other.tsv) include three of the four replies to 12.Qxf8 Rxe2. The last is 13.Qxe7. If Black then plays 13...Rxd2, the only White move outside the Black wins is 14.Nxd2. Other Black choices remain available. Further tests have since ruled out [13...Rxd2](../rxd2/) and [13...Nxe7](../bxe2/) in this continuation. That leaves 13...Rxe7 outside these White wins. The certificates do not settle 11.Qxf7.

From the repository root on Linux with the [week binaries](../../../../../../build.sh), run

```sh
p=bench/deterministic/week/recovery/strike/b7c7/rh2/next/f7
bash "$p/replay.sh" "$PWD/build/cluster-bin" build/check-f7
```
