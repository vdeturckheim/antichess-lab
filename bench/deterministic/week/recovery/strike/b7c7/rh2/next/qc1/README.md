# Two remaining histories after 11.Qxf8 Rxf2 12.Qxe7

**Update.** The [8...g5 proof](../../../g5/) closes both histories and covers all Black replies to 10.Qxe8. The results below describe the earlier sample.

This is a partial White strategy from the [same opening](../f8/), changing White's twelfth move. Thirty verified White wins cover every other Black reply along these two paths.

* 12...Nxe7 13.Nh3 Rxf1
* 12...Rxf1 13.Qxc7 Rxc1 14.Qxc1 Nh6 15.Nc3 Ng8 16.Nd5 Nf6 17.Nxf6 g4 18.Nxg4 f6 19.Nxf6 a5

Neither path has a verdict. An alternative move by White can change the unresolved set. The thirty trees span 608,651 replay visits. After 14.Qxc1 seven of eight Black moves lose, and after 14...Nh6 15.Nc3 seven of eight lose.

The CPU used the shared solver at profiles 13 and 14, with splits at depth ten and repeated searches of unresolved leaves. Revisiting an earlier White move with profile 16 and scale 4 closed the 14...a6 reply. In particular, 15.Na3 f6 16.Nh3 Nh6 17.Nxg5 fxg5 18.Nb5 axb5 19.Qh1 replaced a difficult 19.b4 attempt.

Run the following with the week tools and a fresh directory. The script checks every planned edge, reconstructs the required Black replies and verifies all trees twice.

```sh
p=bench/deterministic/week/recovery/strike/b7c7/rh2/next/qc1
bash "$p/replay.sh" build/cluster-bin build/qc1-check
```
