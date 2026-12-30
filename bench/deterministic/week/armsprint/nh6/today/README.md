# Three candidate replies after 9.Rxh2

The [3.a4 route](../) reaches **9.Rxh2** with Black to play. We tested White counterstrategies against **9...Bd7, 9...Ba6 and 9...Bg4**. All three moves remain open. Each would eliminate 3.a4 if Black could win after it. Even a complete White refutation of all three would leave 9...g5 and 9...Bh3 on this route.

We obtained **103 independently checked White strategies**, covering 178 full histories by reusing 25 of the strategies in four different move orders. Summing the 103 individual counts gives 5,898,651 states and 3,628,545 White decisions. State counts can overlap across strategies. Every count below refers to the given position only.

## Two single gaps on 9...Bd7

White plays 10.cxd7. Both verifiers accepted a White win against 10...Qxd7. Against 10...Kxd7, White offers 11.Rh6 and Black must play 11...gxh6. Continue with 12.Nf3.

| White choice | Black replies beaten | Remaining reply |
|---|---:|---|
| 12.Nf3 | 19/20 | Kc6 |
| 12...Kc6 13.Na3 | 20/21 | f6 |
| 13...f6 14.Kg3 | 19/20 | Qb8 |
| 13...f6 14.Ra2 | 19/20 | e5 |

A White win on **either** of the final two histories could complete a counterstrategy to 9...Bd7. A Black win on one only rules out that particular White choice. The [exact outstanding histories](missing) include both options.

After 14.Ra2 Rc8, a five-piece plan left 36 deferred choices. Searching down to four pieces at profile 14, scale 4 used 1,858,621 slots. Completion took 1.45 seconds and the independent checks agreed on 218,344 states and 128,067 decisions. After 14...e5 15.Nxe5 fxe5, one completion stopped after 30.1 million steps. Even a successful completion there would still require 15...dxe5.

## Four histories, one attack

After either **9...Ba6** or **9...Bg4**, both **10.Rh7** and **10.Rg2** force 10...Bxe2. Playing 11.Rxg7 reaches the same placement and turn in all four cases. The scripts substitute full move prefixes and verify every stream again. This protects against differences in draw history.

* White beats 11...Bxf1. After 11...Bxg7 12.Bxe2 the only capture is 12...Bxb2.
* After 13.Bxb2, White beats 13 of 14 replies. Only 13...f6 remains.
* The next captures are forced, 14.Bxf6 exf6. At 15.Nc3, White beats 11 of 14 replies. The open ones are **15...Qd7, 15...Kf7 and 15...Kf8**.

These are three distinct boards on that branch. A single White continuation on each that passes all four replays could eliminate both ninth moves. Both candidate White moves are included for testing reuse. Only one per bishop move is needed.

## Replay

From the repository root on Linux, with C++23 and zstd, run

```bash
week=bench/deterministic/week
d=$week/armsprint/nh6/today
t=$(mktemp -d)
bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white" "$t/check"
```

This needs no tablebases. [proofs.tsv](proofs.tsv) records the label, byte length in the decompressed [move stream](moves.zst), exact history, result for the mover, expanded tree size, states, decisions and maximum continuation in plies. Both array and bitboard checks must match on all histories. The final stage enumerates legal replies at each Black decision on the way to these wins, then compares the missing set. Its coverage rows contain history, direct wins, replies with deeper work, and total replies. No parent verdict is issued.

## Discovery

[Frontier trials](frontier.tsv) use the [White pilot splitter](../../../routes/shallow/bishop/knight/) with the indicated cutoff, slots, profile, scale and height. [Pilot trials](pilot.tsv) used the direct pilot. Both include unsuccessful searches. The archives preserve [the selected candidate paths](plans.zst), including deeper replacements for stalled subproblems. [methods.tsv](methods.tsv) gives label, paths, completion steps, planner count, states, decisions, completion microseconds and two timing groups for completion and array verification. Timing groups, including [full replay](replay.time), use wall seconds, CPU seconds, peak KiB and exit status. Jobs ran at reduced priority on a shared GB10. The [two failed completions](failures.tsv) give no outcome.

To try the 14.Ra2 Rc8 completion with local WDL and DTZ files, export WDL as a colon-separated list of absolute table directories and use the [pilot build](../../../recovery/strike/ten-g3/pilot/). The guide needs Rust. A different table collection may change the result.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/rebuild.sh" "$t/pilot" F1 "$t/regenerated"
```
