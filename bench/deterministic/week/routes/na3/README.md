# A refutation after 11.Na3

**20.Rd3 wins for White against every legal Black move** in the following antichess line.

```
1.c4 b5 2.cxb5 d6 3.a4 Bh3 4.Nxh3 Nc6 5.bxc6 g5
6.Nxg5 Qb8 7.Nxf7 Qxb2 8.Bxb2 Kxf7 9.Bxh8 e5
10.Bxe5 dxe5 11.Na3 Bxa3 12.Rxa3 e4 13.f3 exf3 14.gxf3 a6
15.Kf2 Nf6 16.e4 Nxe4 17.Bxa6 Rxa6 18.fxe4 Rxa4
19.Qxa4 Ke7 20.Rd3
```

The same result holds after 13.f4 exf3 en passant. Each full history has a 26,029-node certificate after 20.Rd3. Black can move the king to d6, d7, d8, e6, e8, f6, f7 or f8, or push the h-pawn to h5 or h6. Each reply has a verified White win. This rules out **19...Ke7** in this line. Other 19th moves, 11.Na3 and 1.c4 remain unclassified by this experiment.

The [original strategy](../../a4/) tried 14...Nf6. Testing 14...a6 instead produced 207 Black wins on side branches across both histories, with 724,390 nodes in total. The countersearch shows why so many checked side branches still cannot establish the parent position.

## Replay

From the repository root with Bash 4+, gzip and a C++23 compiler, run

```sh
bash bench/deterministic/week/routes/na3/verify.sh > na3-trees.tsv
```

The script rebuilds the sibling list from [both histories](tips.txt), imports the common certificates from the original strategy and replays the new branches under both prefixes. It joins all ten White wins at the tip and verifies the four resulting trees using separate square and bitboard parsers. Output includes the win after 19...Ke7 and the loss for the mover after 20.Rd3 under each prefix.

[Search measurements](attempts.csv) cover 128 selected native DFPN jobs including intermediate trials. Their node counts exclude other exploration, assembly and verification. Each task can be rerun with the [splitter](../../shortcut/) using the key, target, cap, profile, scale and height columns.
