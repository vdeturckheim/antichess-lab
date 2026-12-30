# White wins after 14...Ke7 in both move orders

Both [approaches](../) reach **11...e5 12.Na3 Qg5 13.g3 Qxe3 14.fxe3**. White can now answer **16 of 17** Black replies there. Only **14...d6** remains unproved. This settles one reply at move 14. The count at 11.Kc3 on the first route is still 9/19 and the count at 8.Kxd2 is still 14/16.

After **14...Ke7**, play **15.Nh3**. The table shows the branch that required the most work. Each move in the last column leads into the next row.

| Black to move after | Legal moves | CUDA trees | CPU strategies | Continue with |
|---|---:|---:|---:|---|
| 15.Nh3 | 17 | 16 | 0 | 15...c4 16.Bxc4 |
| 16.Bxc4 | 16 | 10 | 5 | 16...Ke6 17.Bxe6 |
| 17.Bxe6 | 3 | 2 | 0 | 17...Bxa3 18.Bxf7 |
| 18.Bxf7 | 17 | 12 | 4 | 18...Bc1 19.Rxc1 |
| 19.Rxc1 | 10 | 6 | 4 | All covered |

One of the five CPU strategies on move 16 comes from **14...d6 15.Nh3 c4 16.Bxc4 Ke7**. Reversing the order of the two Black moves changes when the halfmove clock resets. We compare the boards and replay the complete result under its new history. No table entries are trusted during verification.

The joined strategy has **24,843,494 distinct states**, **15,212,901 White decisions** and a longest line of **280 plies**. A single reply, **19...h6**, accounts for 21,371,987 states as a standalone proof. Its completion needed 53,555,480 steps. It took 332.16 seconds plus 23.45 and 167.32 seconds for the two checks. A reply count can hide an expensive last branch.

## Reproduce both wins

From a Linux checkout with the week dependencies, GNU time and zstd, run

```bash
week=bench/deterministic/week
p=$week/alternatives/bc6/overlap/king
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$p/replay.sh" "$t/bin" "$t/white" "$t/first"
bash "$p/alternate.sh" "$t/white" "$t/first" "$t/second"
# Optional audit of the 13 inputs at their original histories
bash "$p/check-cuts.sh" "$t/white" "$t/cuts"
```

The [first replay](replay.sh) regenerates all five legal move lists, checks the 46 trees, checks the partition of the 63 moves, combines the policies and requires zero missing branches. The [alternate replay](alternate.sh) uses the same decisions with 8...c5 played first. Both runs require identical reports from the independent array and bitboard verifiers, including the expected history, result, unfolded visits, unique states, winning moves and maximum depth. See [8...b5](first.tsv) and [8...c5](second.tsv).

| Opening route | Array seconds | Bitboard seconds | Larger checker peak, KiB |
|---|---:|---:|---:|
| 8...b5 | 31.66 | 207.82 | 7,114,944 |
| 8...c5 | 37.52 | 217.47 | 7,109,312 |

The [first rebuild and replay](first.time) took 384.85 seconds on a shared GB10, excluding compilation and search. Each `.time` holds wall seconds, peak RSS in KiB and exit status. The [discovery fields](../#discovery-records) are the same as in the earlier study. Files starting with `l` group GPU scores and trees by move number. The move-named files are CPU certificates, signed results and pilot records. For 18...Bb4 and 19...h6 the pilot record ends after the initial attempt. The corresponding `.repeat` records give successful completion steps, plans, states, choices, microseconds and three time triples for completion, array and bitboard replay. These are selected successful branches. They cannot measure relative CPU and GPU search speed.
