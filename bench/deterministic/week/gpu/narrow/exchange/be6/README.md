# 9.Ne2 loses to 9...Qc7

In the position after **1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2 6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5**, Black now has verified wins against **20 of the 21** legal White moves. Only **9.Kc3** remains open at this decision. A Black win against it would rule out one White strategy after 1...Nc6. Earlier White choices would remain.

The [two results](results.tsv) are complete Black strategies with the full opening history. Both independent implementations agree.

| Position after | Unfolded nodes | States | Black decisions | Longest continuation in plies |
|---|---:|---:|---:|---:|
| 17.cxd5 | 164,326,595,737,799 | 288,033 | 164,486 | 124 |
| 9.Ne2 | 164,326,602,747,783 | 336,367 | 186,722 | 140 |

Unfolding counts repeated occurrences every time a branch rejoins another line. It measures neither the search work nor the number of stored positions.

A [follow-up](../../../../recovery/strike/ten-g3/pilot/partition/) reproduces this result using an automatic partition and two smaller strategies via 17...d3. The smallest one here has 122,988 states from move nine.

## How the outstanding line closed

The [queen sacrifice](../../../../alternatives/bc6/pawn/qc7/) had left 10.f4 Qxf4 11.exf4. The [exchange study](../) narrowed the continuation to a single position after

> 11...e5 12.fxe5 Bd6 13.exd6 Ne7 14.dxe7 Kxe7
> 15.Nd4 cxd4 16.Ke2 d5 17.cxd5

Black plays **17...Be6 18.dxe6 Kxe6**. The pawn capture on move 18 is compulsory for White. Black also has 18...fxe6, which this strategy need not use. Our initial test mistakenly required the king recapture to be forced. The replay now checks both legal captures and uses the king.

* White has **15 moves** on move 19. Fourteen admit direct Black strategies. After **19.Ke3**, Black must play **19...dxe3**.
* White then has **13 moves**. Eleven are covered by compact trees. A separate graph handles 20.Nd2. **20.Ba6** forces **20...bxa6**.
* All **12** White replies after that capture have graph proofs. We join the 27 donor streams and 11 trees, then join this proof to the earlier branches at move nine. The independent array and bitboard replayers must each accept all the replies on the original history. This includes repetitions, the quiet-move clock and every promotion choice.

## What the split changed

One plan for the entire 17.cxd5 position stopped at five-piece endings. The first completion attempt spent 58.3 million steps in 105.86 seconds. A resumed attempt used another 87.7 million in 321.37 seconds. Both left partial streams. The alternative was to split at White decisions and delay the endgame handoff to three pieces on each CPU task. Search can still consult larger tables for pruning. All 24 selected CPU streams completed. Three more streams and the eleven trees came from CUDA-assisted searches.

The selected CPU runs took **43.23 seconds in sum** including local checking. The three selected CUDA-assisted streams took **12.12 seconds in sum**. Neither number is elapsed time to discovery. They omit unsuccessful siblings and the other trials. These jobs used different inputs and overlapping schedules, so division of these times would give a misleading speed comparison. A fresh [replay](timing) from the split through move nine took 7.23 seconds on one shared GB10. A separate [full inventory audit](audit.time) on a second host took 9.86 seconds and 212,480 KiB peak process RSS.

## Reproduce

From a Linux checkout, use the [week binaries](../../../../), Bash, C++23, zstd and GNU tools. A single script verifies the new result. The second also regenerates all 21 legal moves and verifies all 20 results including earlier work. Supply the White binaries for the earlier mixed-color study. No tables or GPU are required for verification.

```bash
week=bench/deterministic/week
d=$week/gpu/narrow/exchange/be6
w=$PWD/build/week-tools
bash "$week/build.sh" "$w"
bash "$d/replay.sh" "$w" build/replay-ne2
bash "$week/recovery/pawn/nh4/build.sh" "$w" "$w/white"
bash "$d/audit.sh" "$w" "$w/white" build/all-ninth
```

To repeat the CPU searches use [the pilot build](../../../../recovery/strike/ten-g3/pilot/) with local antichess table directories in `WDL`. Run one rank per host. All seven rank-one inputs also passed a separate cold rerun. Different table availability can change the strategy or prevent discovery. Only verification of the archived moves is independent of those files.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" build/pilot
bash "$d/discover.sh" build/pilot "$rank" "build/repeat-$rank"
```

For the resident [CUDA worker](../../../), use [the two-ply scheduler](../../). The three retained roots are column two of `rank{1,3}/gpu.tsv`. The tree batch uses the move-19 key ending in e2e3 from the rank-zero scout records. Run this once for each root in a separate output directory.

```bash
BUDGETS=145000,850000,3350000 bash "$d/../../run.sh" "$w" "$OWNER" build/choose "$key" 4 14 "$directory"
```

### Data layout

Each rank's `parents.tsv` gives the stream name, history, cutoff, slot and step budgets, profile, scale, result, unfolded nodes, states, choices, depth, wall seconds and number of plan lines. `times.tsv` gives stage seconds and peak KiB. `attempts.tsv` includes failed CPU trials and alternate proofs, with the outcome at the time of collection. `gpu.tsv` has stream name, the six verifier columns and GNU time seconds, KiB and exit status. `scout.tsv` records GPU search rounds, including unsuccessful attempts and deeper follow-ups. CPU process RSS excludes the resident GPU service.
