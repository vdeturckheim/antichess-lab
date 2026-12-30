# The d-pawn changes the rook sacrifice

After [13.Nxh3](../../goal) **13...Rd8**, both 14.d3 and 14.d4 have
checked White wins against 13 of 14 possible Black replies. **14...Rb8**
remains open. The capture rule forces 15.Bxh6, then 15...Bxh6 loses
and 15...Rxb2 forces 16.Bxf8. The first difference appears on the
next move.

| Black reply | After 14.d3 | After 14.d4 |
|---|---|---|
| 16...Kxf8 | Open. 17.Nf4 loses | White wins |
| 16...Rxe2 | Open. 17.Bxe7 Rxe7 loses for Black | Open. 17.Bxe7 Rxe7 loses for Black |
| 16...Rxb1 | Open. 17.Bxe7 loses | Open. 17.Bxe7 Rxa1 loses for Black |

## Why one tempo matters

After 16...Rxb1 17.Bxe7, Black must choose between **17...Rxa1**
and **17...Kxe7**. With the pawn on d3, 17...Rxa1 forces
18.Bxd6 Rxa4 19.Bxc7 Rc4 20.dxc4 a5 21.Bxa5 Kd8 22.Bxd8 f6
23.Bxf6. Black has given away everything and wins. With the pawn
on d4, **19...Rxd4** is compulsory in that line. White can play
20.e4 and force the rook to take on e4. The 28-node White proof
also covers 18...cxd6.

This leaves **17...Kxe7** as the one unresolved reply to 17.Bxe7
in the d4, ...Rxb1 branch. Then 18.Rxb1 is forced. The verified
18...Ke6 reply loses to 19.d5. The same move beats 18...Ke6 on the
other branch, 16...Rxe2 17.Bxe7 Kxe7 18.Kxe2. Even those similar
positions need separate proofs. The latter strategy uses 17,631 tree
nodes compared with 15 on the rook recapture.

The two other Black wins cover the tempting detour 14.Ng5 hxg5
15.d3 or 15.d4, both answered by 15...d5. These four Black wins and
34 White wins total 18,340 tree nodes. [Remaining](remaining) lists
the five replies still needed at move 16, three in the d3 study and
two in d4. A win on **either** complete route would refute 13...Rd8.
Neither route is complete.

## A second proven continuation after 18.Rxb1

On the d4 line through 16...Rxb1 17.Bxe7 Kxe7 18.Rxb1,
White can beat **18...Kd7** by 19.cxd7. Taking the king leaves
Black with seven legal pawn pushes. The candidate uses different
offers depending on which pawn moves. After 19...a5 it plays
20.Rb3 and after 19...a6 it plays 20.Rb6. Against 19...f6 it
offers the a-pawn with 20.a5.

The [verified strategy](cxd7.sign) contains **4,988,261 states,
3,165,118 White decisions and a maximum depth of 171 plies**.
Its expanded proof tree would visit 1,040,965,123,335,903,153,941
nodes. The compressed archive stores the choice index at each
White decision. Both 18...Ke6 and 18...Kd7 lose, leaving nine
of eleven replies unclassified here.

To repeat the search, use the [pilot tools](../../../../recovery/strike/ten-g3/pilot/)
and point `WDL` at local antichess tables. With the tools in
`pilot_bin` and the paths from the replay commands below, run

```sh
export PILOT_SIDE=white PILOT_SIGN=-1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1
k=$(cut -f1 "$d/cxd7.sign")
"$pilot_bin/pilot" "$k" 4 27500000 14 5 >"$t/plan"
"$pilot_bin/finish" "$k" "$t/plan" 59000000 "$t/proof"
```

The pilot expanded 3,134,718 nodes, producing 279 proposed
four-piece exits. Completion used 20,947,458 steps. [Timings](guide.time)
give elapsed seconds, CPU user seconds and peak resident KiB for the
pilot, completion, array replay and bitboard replay.

## Reproduction

Use the repository's week binaries on a Linux host with C++23,
zstd and SQLite. From the repository root run

```sh
week=bench/deterministic/week
d=$week/armsprint/bh3/nxh3/rd8
t=$(mktemp -d)
bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white" "$t/replay"
```

Replay regenerates the legal Black replies and forced White captures.
Each line of [trees.sign](trees.sign) records the full opening history,
a win for the side to move and the proof size. The array and bitboard
checkers must agree. No table files are required for replay.
[Replay timing](replay.time) reports seconds elapsed, CPU user
seconds and peak resident KiB with prebuilt week binaries.

[CPU probes](cpu.tsv) include all 21 first White choices, both
17.Bxe7 diversions, follow-ups and a reverse search after 18.Rxb1.
Repeat any row using
`"$t/bin/jobs/split" "$history" "$target" "$budget" "$profile" "$scale" "$height" "$t/gaps"`.
The 88 probes expanded 520,632,560 nodes, including overlapping
searches. [Guided attempts](guided.tsv) are twelve unsuccessful
probes with four-, five- or six-piece exits. Columns give history,
target, sign, piece limit, slots, profile, scale, proof number,
disproof number, expansions, slots used, cache hits, WDL requests
and hits, elapsed and CPU user seconds, then peak KiB. The WDL
files available during search affect these figures.
