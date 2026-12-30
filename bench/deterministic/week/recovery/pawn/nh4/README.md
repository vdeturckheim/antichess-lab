# A compact White strategy after 18...Nh4

After **1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 d6 5.Qxc6 d5 6.cxd5 Qxd5 7.Qxe8 Qxa2 8.Rxa2 Bh3 9.Qxa8 Bxg2 10.Rxa7 Bxf1 11.Rxc7 Bxe2 12.Rxe7 Nxe7 13.Qxf8 Rxf8 14.Ne2 Rxf2 15.Kxf2 g6 16.Nf4 h6 17.Nxg6 Nxg6 18.Rg1 Nh4**, White wins with **19.Kf3**. The [manifest](manifest) stores the exact history in coordinate notation. Its second field indicates that a stream is present.

The [proof](1.dag) stores 824 White choices in 4,133 bytes. The two CPU checkers agree on 1,401 distinct positions, 16,667,631 positions counting every visit and a maximum of 92 more plies. These counts describe the strategy, not the number of positions the search examined. The verdict applies to this continuation only.

## Why the tree exporter missed this win

The search first handles the short 19...Nxf3 20.Rg8 Nxh2 continuation. The difficult sibling runs 20...Nxd2 21.Bxd2 h5 22.Rg2 h4 23.Nc3 h3. A second DFPN search found a candidate beginning with **24.b4**. It exceeded the two-million-node JSON extraction budget.

[split.cpp](split.cpp) reads the solved search graph before tree expansion. It retains a minimum-height witness among the visited winning continuations at each White position. This matters when a board occurs again inside a longer finite line. Keeping the first encountered move can introduce a cycle. The output contains only UCI moves at first visits to nonterminal White positions. Black's replies are all generated locally and visited in lexicographic UCI order. Each checker rejects cycles, a repeated prefix position, risky draw clocks, missing choices, illegal moves and trailing data.

[build.sh](build.sh) generates White variants of the existing search, joiner and two replay programs. The square-array and bitboard implementations replay the full history and compare all six output fields. The [signed result](signed) records history, outcome relative to the side to move, expanded tree size, unique states, White choices and height in plies.

## Reproduction

Start from the [week build](../../../README.md) on Linux. Use new paths for both output directories. Neither a GPU nor an endgame database is required.

```sh
p=bench/deterministic/week/recovery/pawn/nh4
w=$PWD/build/cluster-bin
bin=$PWD/build/white-dag
bash "$p/build.sh" "$w" "$bin"
bash "$p/test.sh" "$bin"
bash "$p/regenerate.sh" "$w" "$bin" "$PWD/build/nh4-search"
```

The first search used 136 million slots, profile 13, scale 10 and frontier depth 10. It expanded 127,402,941 nodes. The second used 98 million slots at the same profile and scale, expanding 34,145,012 nodes. The reproduction script requires a byte-for-byte match for both the stream and the replay report. The tests also reject a truncated stream, a duplicate stream, an illegal first move and a join with no evidence.
