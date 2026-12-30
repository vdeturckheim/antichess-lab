# Six more verified replies under 19...Ne8

The [1.c4 c6, 15...a6 line](../../) still has one outstanding reply to 19.Nh3 after the [19...Ne4 result](../rise/). The route here tries **19...Ne8 20.Ng5 Nf6 21.Nxh7 Nxh7 22.h5**. White can avoid losing against six more replies. Two moves still require work.

```text
After 22.h5

8  . . k . . b . r
7  . . . . p p . n
6  . . . . p . . .
5  . . . . . . . P
4  . . . . . . . .
3  . . . . . P . .
2  P . . K . . P .
1  R . B . . . . R
   a b c d e f g h   Black to move
```

Both independent verifiers accepted the [joint safety strategy](six.zst) from **22...Kb8, Kd7, Kc7, Kb7, f6 and f5**. The [checks](six.stats) cover 42,805,749 states, 28,761,620 White choices and 155,813,142 Black moves. A safety policy ensures White cannot lose. A cycle in the policy does not establish an exact draw.

## Two remaining decisions

* **22...Bh6 23.Rh2 Bxd2 24.Bxd2** has twelve verified White wins in fifteen legal replies. Black can still try **24...Rf8, Re8 and f6**. After **24...f6 25.Bg5**, taking with the knight loses for Black. After **25...fxg5 26.g4** ten of twelve continuations lose for Black. The remaining two are **26...Re8** and **26...e5**.
* **22...e5 23.f4 exf4 24.g3 fxg3** has three separate candidate strategies. Each has thirteen verified White wins out of fifteen replies. **25.Rh4** still needs **25...Bh6** and **25...g2**. Both **25.Ke1** and **25.Kd1** still need **25...Bh6** and **25...Ng5**. Results from distinct White choices cannot be mixed to remove a Black reply.

Two verified Black strategies rule out attractive shortcuts after **25.Rh4 g2**. **26.Ra4 Bh6** loses for White in the 104,113-node certificate, and **26.Rh3** loses to **26...f5** in the 84,964-node certificate. [counters.sh](counters.sh) checks both full histories. These two outcomes rule out individual moves only.

## Quantifying the remaining work

[replay.sh](replay.sh) separately checks 22 older White wins, [62 new White wins](finite.zst) and the six new safety histories. Each of the three move-25 choices gives a conditional frontier with 64 verified leaves and six explicitly unresolved histories. The first four unresolved histories belong to the Bh6 line. The final two belong to the chosen e5 line. Both move generators count the same 79 Black moves and ten White choices before those leaves. Their structural traversal includes the unresolved histories as placeholders. **19...Ne8 is still open.** Neither this ratio nor the state count is a percentage of the search remaining.

[The six selected seeds](plans.tsv) expanded 56,017,252 nodes in 51.85 seconds summed across commands. [Joint completion](times.tsv) took 329.77 seconds. The independent bitboard and mailbox replays took 58.76 and 66.23 seconds with the 110 million state limit. A separate full offline replay with a lower memory limit took 111.52 seconds including the finite proofs and all three joins. The [finite searches](split.tsv) used separate DFPN runs. These are individual wall times on a shared GB10. They exclude compilation and discarded trials.

## Reproduce offline

From the repository root on Linux, use Bash, C++23, zstd and the week build dependencies. No GPU, database or external tables are needed.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rise8
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/../king/forest/build.sh" "$t/forest"
bash "$d/../rise/check.sh" "$t/forest" "$t/checks"
bash "$d/../pawns/closure/build.sh" "$t/join"
POLICY_STATES=52500000 bash "$d/replay.sh" "$t/week" "$t/checks" "$t/join" "$t/replay"
bash "$d/counters.sh" "$t/week" "$t/counters"
cat "$t/replay/h1h4.open"
```

Rerun the finite searches with no tables. The script compares both archives byte for byte.

```bash
bash "$w/alternatives/d5/build.sh" "$t/week/jobs" "$t/split"
bash "$d/discover.sh" "$t/split/split" "$t/finite"
```

To regenerate the safety policy, set `WDL` as described in the [pilot](../../../../../../../recovery/strike/ten-g3/pilot/). Table coverage can affect the proposed strategy.

```bash
p=$w/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
bash "$p/build-policy.sh" "$t/policy"
bash "$d/regenerate.sh" "$t/pilot" "$t/policy" "$t/regenerated"
```
