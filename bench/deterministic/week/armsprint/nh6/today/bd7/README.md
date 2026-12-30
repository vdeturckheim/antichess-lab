# Two earlier White choices against 9...Bd7

**9...Bd7 remains open.** After [9.Rxh2](../../) Bd7 the only legal White capture is 10.cxd7. White has a checked win against 10...Qxd7. After 10...Kxd7, two new alternatives to 11.Rh6 each beat 19 of 20 legal Black moves.

| White choice | Remaining Black move | What the checks establish |
|---|---|---|
| 11.Ra3 | 11...Kc6 | The win against 11...Qc8 took a 520,177-state strategy. After 11...Kc6 the 12.Rh6 sacrifice and 12.Re3 both need further work. |
| 11.d3 | 11...g5 | 12.Bxg5 is forced. White beats 18/20 replies. Only 12...Qb8 and 12...Bh6 remain. |

The two challenges after 12.Bxg5 differ.

* After **12...Qb8 13.Bxe7**, White beats both recaptures on e7. The gap is **13...Qxb2**. After 14.Bxd6, four of six Black replies lose, leaving ...cxd6 and ...Kxd6. After 14.Bxf8, ...Qxa1 and ...Qxb1 are the gaps.
* After **12...Bh6**, Black beats 13.Rxh6 with ...Rb8 and 13.Bxe7 with ...Qxe7. The third choice **13.Bxh6** beats 20/21 replies, including a 2,414,490-state win against 13...Ke8. The only gap is **13...Qf8 14.Bxf8 Rxf8**. Black already wins against 26/28 White moves here. Only 15.Nh3 and 15.Rh8 remain. This branch tests whether the 11.d3 idea survives.

Counts refer to the legal choices at one point. One opposing reply can defeat an entire strategy. For example, White beats 19/20 replies after 11.d4 but Black wins the twentieth, so 11.d4 loses.

## Progress on the earlier route

Follow [11.Rh6 gxh6 12.Nf3 Kc6](../). Black wins against 20 of 25 White choices, leaving 13.Na3, 13.Ng5, 13.Nd4, 13.Ne1 and 13.e3. Under **13.Na3 f6** the two [previously reported](../missing) gaps are still open.

* After **14.Ra2 e5 15.Nxe5**, the **15...fxe5** branch is a verified White win via **16.b3**. The four-piece search used 55,901,826 slots. Completion built 3,514,097 states with 2,228,201 White decisions and maximum depth 180. The alternative **15...dxe5** is substantially more resistant. Black wins after 17/20 White moves. Only 16.Bg2, 16.b4 and 16.e3 remain.
* After **14.Kg3 Qb8**, Black wins after 23/29 White moves. This includes wins via ...Qxb2 against both 15.d3 and 15.d4. The remaining tries are 15.Nb5, 15.b3, 15.b4, 15.Nd4, 15.Ne5 and 15.Ng5.

## Independent replay

The archive contains 2,590 JSON trees and 15 compact graphs. These are 2,605 distinct full histories, including 2,358 White and 247 Black wins. Histories can transpose or overlap. No table files, cluster services or earlier archives are required. From the repository root on Linux with Bash, C++23, SQLite development headers and zstd, run

```bash
week=bench/deterministic/week
d=$week/armsprint/nh6/today/bd7
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/tools"
bash "$week/recovery/pawn/nh4/build.sh" "$t/tools" "$t/white"
bash "$d/replay.sh" "$t/tools" "$t/white" "$t/check"
bash "$d/transfer.sh" "$t/tools" "$t/swaps"
```

Both independent engines check every strategy in the original history. [coverage.tsv](coverage.tsv) counts only direct results for the listed parents. [ladder.tsv](ladder.tsv) additionally propagates checked outcomes over the exact legal moves of the represented prefixes. Columns are history, mover (+1 White, −1 Black), legal moves, White wins, Black wins, missing moves, verdict. Zero in the final column means unresolved. The history keys use x followed by UCI moves. There are no promotions before these certificate roots, so [audit.sh](audit.sh) can process those prefixes four characters at a time. Promotions inside each certificate are checked by the engines.

## Search reproduction

We changed sides as well as move order. A native splitter first tested every move, looking for opposing wins that could discard a whole candidate. Deeper searches targeted moves that had few uncovered replies, with extra probes in the opposite direction. Only complete, replayable strategies were counted. Endgame tables guided search. None of their labels appear as axioms in the proofs.

[split.csv.zst](split.csv.zst) gives 4,385 sample trials in the order key, side, slots, profile, scale, height, expanded, used, kept, pending, wall seconds. [pilots.tsv](pilots.tsv) gives selected trials with key, engine, side, sign, cutoff, slots, profile, scale, PN, DN, expanded, used, hits, probes, known, wall seconds, user CPU seconds, peak KiB, exit. [graphs](graphs) links IDs and winners. Each corresponding directory contains the proposal, signed result and timings. Timing groups use wall seconds, user CPU seconds, peak KiB and exit status on a shared GB10 under reduced priority. A cap, failed proposal or timeout carries no verdict.

For optional regeneration, the pilot build requires Rust. Supply local WDL and DTZ directories. A different collection can change the search. The following commands rebuild the prefix splitter and regenerate a small checked Black win after 13.Ne5 dxe5. Use Ef6e5 for the larger White win. Omit FRESH to use the saved proposal.

```bash
bash "$d/build-split.sh" "$t/tools/jobs" "$t/split"
zstd -dc "$d/split.csv.zst" >"$t/sample"
IFS=, read -r key side slots profile scale height rest <"$t/sample"
"$t/split/split" "$key" "$side" "$slots" "$profile" "$scale" "$height" "$t/open" >"$t/trees"
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
WDL=/path/to/tables FRESH=1 bash "$d/generate.sh" "$t/pilot" RNE "$t/regenerated"
```

## Prefix transfers

[transfer.sh](transfer.sh) verifies 723 additional histories using the existing JSON strategies. After 10...Kxd7, swapping **11.Ra3 Kc6 12.Rh6 gxh6** to **11.Rh6 gxh6 12.Ra3 Kc6** gave 350 successful replays. The halfmove counters are 0 and 2 respectively. After 11.Rh6 gxh6, swapping **12.Nf3 Kc6 13.Na3** to **12.Na3 Kc6 13.Nf3** gave another 373. Both engines rechecked every substituted history, including 628 White and 95 Black wins. These are reuses of existing strategies and are excluded from the direct counts above.
