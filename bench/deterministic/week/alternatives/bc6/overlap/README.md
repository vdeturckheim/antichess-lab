# One position inside both outstanding defenses

The [7.e3 strategy](../bridge/) reaches **8.Kxd2** after 1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2 6.Bb2 Rxb2 7.e3 Rxd2. Both remaining Black moves can lead here.

| First move | Continuation | Halfmove clock |
|---|---|---:|
| 8...b5 | 9.cxb5 Ba6 10.bxa6 c5 11.Kc3 | 1 |
| 8...c5 | 9.Kc3 b5 10.cxb5 Ba6 11.bxa6 | 0 |

[The boards](both) agree, including the side to move and absence of en passant. We replay every strategy under both histories. The order matters. For example, **8...b5 9.cxb5 c5** would force 10.bxc6 en passant. The bishop exchange in the first row takes place before the c-pawn advances.

White now beats **9 of the 19** replies under either history. The [previous 8...c5 study](../pawn/) had eight. The extra win comes from **11...e6 12.Na3**, with 6,233 distinct states and a maximum length of 36 plies. The result covers just one reply on move eleven. Several other defenses remain both here and earlier on the two routes.

## Why the f-pawn matters

The same knight move nearly answers the two-square advance. After **11...e5 12.Na3**, White beats **25 of 26** moves. The last one is **12...Qg5**. Now **13.g3** offers the queen a choice of pawns.

* After **13...Qxg3**, White wins with **14.hxg3**. We could reuse part of the verified strategy for 12...Qh4 13.g3 Qxg3. The resulting proof has 1,415,010 states.
* After **13...Qxe3 14.fxe3**, White beats **15 of 17** replies. The [subsequent proof against 14...Ke7](king/) raises that count to **16 of 17**, leaving **14...d6**. Against that move the [15.Nh3 c4 16.Bxc4 continuation](nh6/) has one remaining defense. The alternative recapture 13...Qxg3 14.fxg3 gives this exact same position. Both legal histories are included separately.

After **14...f6 15.Nh3**, only **15...h6** survived the initial screen. White wins there with **16.Be2**. CPU search supplied the last two strategies, for 16...d6 and 16...Ke7. Reassembly gives a win after 14...f6 with 812,855 states, 473,829 White choices and a maximum length of 144 plies. Both independent engines accepted it under all four combinations of the opening and queen captures.

## Reproduce the verification

```bash
week=bench/deterministic/week
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$week/alternatives/bc6/overlap/replay.sh" "$t/bin" "$t/white" "$t/replay"
```

The [replay](replay.sh) regenerates legal children, verifies the 72 GPU trees and six CPU proofs with the two engines and assembles a separate strategy for each test position. It compares all 96 verified wins for each opening history with the [stored results](wins). Several rows are descendants or transpositions of other rows. Adding them would overstate coverage. The [coverage](coverage) rows give the number of verified White wins, legal Black replies and the uncovered moves. Neither GPU access nor table files are needed. [One run](replay.time) on a shared GB10 took 103.12 seconds and peaked at 484,224 KiB, excluding builds.

### Discovery records

The `.scores` files contain the requests for the selected parent from each larger GPU screen. [Scout](../../../gpu/scout.cpp) records the full history, proof and disproof numbers, final expansion count, verified sign, slot cap, attempts, total expansions, initial proof and disproof numbers and rejection flag. A zero sign leaves the outcome open. The matching `.zst` files store replayable tree certificates.

The six move-named `.pilot` files contain the [pilot](../../../recovery/strike/ten-g3/pilot/) request and successful run measurements. Columns are history, exit size, slot and completion caps, profile, scale, proof and disproof numbers, expansions, occupied slots, reuses, probes, hits, preliminary states and choices, discovery microseconds, guide steps, plans, final states and choices, completion microseconds and total seconds including verification. Search used local antichess tables through six pieces. These records exclude unsuccessful trials. File availability varied between workers and may change discovery. Each `.sign` records the independently checked result of its matching compressed move stream.
