# 18.Ke3 against the g-pawn

This is the **12...Qb8** sibling of the 12...Kb5 investigation. In the 9...Bd7 line continue 10.cxd7 Kxd7 11.Ra3 Kc6 12.Re3 Qb8 13.Rxe7 Qxb2 14.Rxf7 Qxd2 15.Rxc7 Kxc7 16.Nxd2 g5 17.Rh6 Bxh6 18.Ke3. The [full history](prefix) ends with Black to play.

Both independent checks found White wins against **19 of 20** legal replies. Summing the separate replays gives 1,089 states and 471 decisions. The only uncovered reply is **18...Bf8**. This leaves 18.Ke3 and the opening undecided.

From the repository root on Linux with zstd installed, run

```bash
week=bench/deterministic/week
t=$(mktemp -d)
bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$week/armsprint/nh6/today/kb5/replay.sh" "$t/bin" "$t/white" "$t/replay"
```

Replay regenerates the legal replies, separates the 19 compressed White move streams by decision count, checks each from the start and compares both outputs with [sign](sign). Its columns give history, outcome for the mover, expanded nodes, states, White decisions and maximum depth. No table files are required.

The first row of [search](search) used the White frontier tool from [knight](../../../../routes/shallow/bishop/knight/) with six-piece pruning. We kept the [paths](paths.zst) for the 19 complete children and ran finish-small separately with 18M steps, merge first, depth 14, deferral enabled. Three additional runs from 18...Bf8 stopped short. Search columns give history, cutoff, slots, profile, scale, height, wall and CPU seconds, peak KiB, exit status, the word total, proof and disproof numbers, expansions, used slots, extracted fragments and open leaves. These search scores supply no verdict.

After 18...Bf8 the replay also checks nine Black wins against White's 18 legal choices. The other nine choices are listed in the output file `remaining`. The [screen](probes.csv) used the prefix-aware split tool with target black, 934,000 slots, profile 14, scale 0 and depth 2 per child. Only complete direct refutations enter the archive.
