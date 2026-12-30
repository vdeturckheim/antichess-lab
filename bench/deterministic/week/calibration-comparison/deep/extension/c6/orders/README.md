# Three move orders after 9...g5

Start at [this position](anchor) in the 1.c4 c6 experiment, after 7...Nxa6 8.Ra1 Nc7 9.b4 g5. We can rule out 12 of the 25 legal White moves with complete Black wins in [this collection](checked.tsv). For instance **10.Ke1 Rd8** forces a choice between 11.Bxg5 and 11.Qxd7. Both lose for White. The combined proof at 10.Ke1 has 15,490 nodes.

| History after 9...g5 | White choices with verified Black wins | All White choices |
|---|---:|---:|
| White to move | 12 | 25 |
| 10.b5 Nxb5 | 21 | 24 |
| 10.f4 gxf4 | 14 | 23 |
| 10.b5 Nxb5 11.f4 gxf4 | 21 | 22 |
| 10.f4 gxf4 11.b5 Nxb5 | 21 | 22 |
| 10.b5 Nxb5 11.Ba3 Nxa3 | 11 | 24 |
| Each of the three lines below | 11 | 22 |

At 10.b5 Nxb5 the three unresolved moves are 11.Ba3, 11.Qa4 and 11.f4. On the 11.f4 route **12.Ba3 is the only remaining White candidate** after the compulsory pawn capture. Its reply 12...Nxa3 is also compulsory. This makes the following three histories useful together.

* 10.b5 Nxb5 11.f4 gxf4 12.Ba3 Nxa3
* 10.f4 gxf4 11.b5 Nxb5 12.Ba3 Nxa3
* 10.b5 Nxb5 11.Ba3 Nxa3 12.f4 gxf4

`r3kbnr/p2ppp1p/8/8/5p2/n7/P2KP1PP/R2Q1BNR w - - 0 13`

The assembly script checks every compulsory Black reply, then checks the full FEN of the two shared positions. It tries the same Black strategies from each history. Each transferred tree must independently survive both replays, including repetition and quiet-clock checks. The [remaining keys](open) are unknowns. The table counts overlap. They cannot be added to measure solution progress.

The [11.Qa4](open) route also has a tactical restriction. After 11...Nc3 White loses on 12.Kxc3 and 12.Qxd7, leaving 12.Qxa7 Rxa7 13.Kxc3 Rxa2. The natural 14.Rxa2 loses to 14...d6. In contrast, after 14.Bxg5 the move 14...Rxe2 loses for Black and 14...Rxa1 remains open.

## Offline reproduction

Use Bash, GNU time, awk, zstd and the same [week build](../../../../../) as the [rook study](../rook/). Start from the repository root.

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/c6/orders
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/offline"
bash "$d/search.sh" "$t/bin" "$t/fresh"
```

The [archive](wins.zst) contains 221 JSON proof trees, with both Black and White results. Each checked row records a history, the result for the side to move and the node count. Replaying all 286 unique trees after transfer and composition took 0.14 and 0.28 seconds in the two independent checkers on a shared GB10. Removing the response to 11.Qxd7 breaks the 10.Ke1 proof in the negative test.

The [161 recorded cold runs](search.tsv) expanded 140,667,596 nodes using scale 4. Summed per-process elapsed time was 44.65 s with a peak RSS of 506,880 KiB, excluding exploration, compilation, composition and verification. The reproduction script compares the search counters and exact trees. No tablebases are required.

To test additional full-history JSON certificates below the same root, concatenate them with `$t/offline/trees` and run `bash "$d/assemble.sh" "$t/bin" more.tsv "$t/extended"`. The resulting `selected` file contains the checked Black wins for individual White choices. The `open` file tracks all other choices.
