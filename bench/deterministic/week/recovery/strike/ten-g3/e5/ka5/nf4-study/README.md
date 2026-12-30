# White wins after 21...Nf4

After [21.Bxd2](../next/) **21...Nf4**, compulsory captures give **22.Bxf4 exf4**. White can play **23.Kc5**. The first batch proved White wins after 11 of 14 legal Black replies. The certificates against [23...Ra8 and 23...Rg8](rooks/) and [23...Rf8](rf8/) complete all **14 of 14**. Counting the streams separately gives 18,157,678 states, including transpositions shared across proofs.

The tactical idea after some rook moves is **24.Kd6 cxd6 25.c5 dxc5**. Antichess lets White offer the king on d6. A second approach, **24.g6 hxg6 25.Rd2**, offers a useful transposition. Each of the three rooks can reach d8 and after **25...Rd8 26.Rxd8** the board and side to move coincide. Strategies found from that board still need replay from every incoming history.

## Search observations

[The CPU probes](probes.tsv) cover all 21 White moves on move 23 and all 21 White moves after each of the three rook replies. Each batch used native DFPN and a shared table of 74.6 million slots. The first batch used a 3.61 million slot limit per position with profile 14 and scale 4. The second used 1.52 million slots with profile 16 and scale 4. A two-ply split recorded deferred work.

Among these first-pass move-23 probes, 23.Kc5 had the highest ratio of proof number to disproof number from Black's turn. Its ten candidate fragments and four deferred branches motivated deeper work. Counts depend on order and table reuse. Search statistics have no role in certificate acceptance.

## Independent replay

The [eleven histories](manifest) start at the initial position. The array and bitboard checkers agreed on the [results](sign.tsv) for all eleven. Summing each stream separately gives 3,393,928 states and 2,157,119 White decisions, including any repeated states across streams. The reply 23...f3 accounts for 3,376,649 states.

[Timings](stats.tsv) on one Linux GB10 host sum to 54.95 seconds for table-guided completion from the archived plans, 4.66 seconds for array replay and 18.09 seconds for bitboard replay. These exclude search and compilation.

Run from the repository root on Linux with Bash and Zstandard. Replay uses explicit moves and needs no tables.

```sh
week=bench/deterministic/week
d=$week/recovery/strike/ten-g3/e5/ka5/nf4-study
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/white"
bash "$d/rooks/replay.sh" "$t/white"
bash "$d/rf8/replay.sh" "$t/bin" "$t/white" "$t/last"
```

For optional regeneration from the selected plans, use compatible local antichess WDL and DTZ files matching the [earlier inventory](../next/tables.sha256).

```sh
export WDL=/path/to/local/tables
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/regenerate.sh" "$t/pilot"
```
