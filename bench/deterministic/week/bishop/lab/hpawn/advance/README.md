# The rook sacrifice after 9.b4

The [starting line](../root) is **1.c4 b5 2.cxb5 d6 3.b6 cxb6 4.g4
Bxg4 5.f3 Bxf3 6.Nxf3 g5 7.Nxg5 h5 8.Nxf7 Kxf7**. As in the
[previous experiment](../README.md), this is antichess. Captures
are compulsory, kings can be given away and stalemate wins.

**Black wins against 9.b4 via 9...h4.** The [previous search](../pending)
left three gaps, all on move 22.
[The combined proof](graphs.sign) contains 4,218,199 distinct states,
2,625,059 Black decisions and a maximum of 196 plies after 9.b4.
The three subgraphs together count 6,649,348 states when checked
separately. The combined graph can reuse one strategy each time
a position recurs, provided both verifiers accept it.
Joining and checking the parent took 43.41 seconds after finding
the subproofs.

This adds one Black win to the previous 15 of 19 White ninth moves
under 7...h5. The count is for these two packages alone. It says
nothing about the overall outcome after 7...h5 or 1.c4.

## The three missing answers

One way White can test 9...h4 is 10.Rg1 Kg6 11.Rxg6 Rh7 12.Rxd6
exd6. White captures Black's king on move 11. After 13.Na3 Rb7
14.h3 Rh7 15.Nc4 d5 16.Nxb6 Bxb4 17.Nxd5 Qxd5 18.a4 Qxd2, the
two orders of recapture lead to different problems.

* 19.Bxd2 Bxd2 20.Qxd2 Rh6 21.Qxh6 Nxh6 **22.Kf2**. The guided
  proof starts 22...Nc6. Its independent replays covered 3,226,554
  states and 170 plies.
* 19.Qxd2 Bxd2 20.Bxd2 Nc6 21.Bb4 Nxb4 **22.Ra2**. The capture
  22...Nxa2 is forced. A GPU screen found Black wins against four
  of seven White replies. The remaining 23.Kf2, 23.e3 and 23.e4 all
  resisted individual searches with 18.4 million slots. A single
  search at 22.Ra2 with 68.9 million slots produced 2,262 candidate
  exits in 48,135,929 expansions. Completion and both independent
  replays then covered 3,120,039 states.
* The third gap came earlier in the choice of strategy, after
  13.Kf2 Nh6 14.Kg3 hxg3 15.hxg3 Qh4 16.gxh4 a5 17.bxa5 bxa5
  18.Na3 Na6 19.Nc2 Rd8 20.Qe1 Nb4 21.Nxb4 axb4 **22.Ba3**.
  The resulting proof begins 22...bxa3 and has 302,755 states
  and 132 plies.

## 9.h3 remains open in this search

For **9.h3 Nh6 10.Rg1 Bg7 11.Rxg7 Kxg7 12.d3**, the [old plan](../pending)
used 12...Qc8. After 13.Bxh6 Kxh6 14.Qc1 Qxh3 15.Qxh6 Rxh6
16.Bh3 Nd7 17.Bxd7, [13 White wins](refute.sign) exclude 13 of
19 candidate replies. [Six](old-open) passed that screen without
a decision.

The alternative **12...Qc7 13.Bxh6 Kxh6** lets Black capture either
a queen on c2 or a knight on c3. This introduces a useful transposition.
After 14.Qc1 Qxc1 the queen has reached c1 from either c8 or c7.
The earlier search conducted via c8 supplied two large strategies,
starting at 19.bxa6 en passant and 19.exd5. The graph built from
14.Qc1 via c7 passed both checks on the new history, with 3,436,094
states and 194 plies.

* Against 14.Qc2 Qxc2, **15.d4** loses via 15...Qxb2. The combined
  graph has 3,301,133 states and 184 plies. After **15.Na3 Qxe2
  16.Kxe2**, [12 of 20 Black decisions](defense.sign) allow verified
  White wins. The proposed 16...e6 beats 17 of 19 replies in
  [the supporting proofs](support.sign), leaving 17.Nc2 and 17.Nb1.
* Against 14.Nc3 Qxc3 15.bxc3 d5, **16.Kf2** loses. The graph has
  179,961 states and 126 plies. The remaining gap is 16.Qa4.

The replay checks 123 supporting trees and the exact [missing histories](remaining) from
9.h3. All numbers refer to this selected strategy. A different plan
could change which moves need solving.

## Independent verification

Run from the root of the repository on Linux with C++23, SQLite and zstd.

```sh
week=bench/deterministic/week
d=$week/bishop/lab/hpawn/advance
t=$(mktemp -d)
bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/test"
```

No tablebase files are needed for verification. Both the array and
bitboard replays use the full move history. The [graph rows](graphs.sign)
give history, result for the side to move, expanded tree size, unique
states, decisions and height. The replay also decodes the 12.d4
graph from the prior package. [Elapsed time](replay.time) is
reported in seconds, followed by user CPU seconds and peak KiB.

## Search records

[Native probes](cpu.tsv) use
`"$t/bin/jobs/split" "$history" "$target" "$budget" "$profile" "$scale" "$height" "$t/gaps"`.
The [resident GPU trace](trace.tsv) gives batch, history, proof
and disproof numbers, expansions, result and budget. [GPU timings](gpu.tsv)
come from the counter128 scout. The probes covered different sets
of positions and do not estimate CPU versus GPU speedup.

[Guided probes](pilots.tsv) include successful and unsuccessful
searches. [Completion](completed.tsv) records guide steps, plan entries,
states, choices, runtime, memory and independent checks. With
[the pilot executables](../../../../recovery/strike/ten-g3/pilot/)
in `bin` and local antichess tables in `WDL`, the last gap was
searched as follows.

```sh
export PILOT_SIDE=black PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1
key=$(sed -n '2p' "$d/../pending")
"$bin/pilot" "$key" 4 68900000 14 5 >"$t/proposal"
"$bin/finish" "$key" "$t/proposal" 51800000 "$t/last"
```

Table coverage affects the proposal. The 16.Kf2 search used a
four-piece exit limit, `WDL_PIECES=4`, `PILOT_PATH_LIMIT=511` and
`finish-small` with 135 million steps. In all cases the archived
moves determine the verified result. A zero proof number by itself
supplies no decisive evidence.
