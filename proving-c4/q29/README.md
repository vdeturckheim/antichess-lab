# 15.g3 is the only remaining White candidate here

After 1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxd2 6.Kxd2 Ne7 7.Qxc7 Nd7 8.Qxa7 Rxa7 9.b4 Rxa2 10.Rxa2 Ba6 11.bxa6 g5 12.a7 Nc5 13.bxc5 Kd7 14.c6 Kxc6 the position is

```text
5b1r/P3np1p/2k1p3/6p1/8/8/R2KPPPP/2B2BNR w - - 0 15
```

There are 30 legal White moves including five promotions. The supplied strategies rule out a forced White win on 29, conditional on the external WDL data. **15.g3 remains unclassified by this package.** This is a local reduction. Neither the opening nor the value of any earlier position follows from it alone.

- 22 continuations have terminal-only Black wins. No table lookups occur on rows with zero frontier.
- 15.g4 and 15.h4 have Black wins conditional on strict Win probes.
- 15.Ra3 Bh6, 15.Ra1 Nd5, 15.Ke3 Bh6, 15.f3 Bh6 and 15.f4 gxf4 have Black nonloss certificates. Nonloss means White cannot force a win. It leaves open whether Black can force a win.

The last case requires particular care. After 15.f4 gxf4, Black can play 16...f3 against both 16.h3 and 16.h4. Then 17.exf3 Kb5 and 17.Nxf3 e5 lose for White. Against 17.gxf3 Black uses ...Nf5 in the h3 line and ...f6 in the h4 line. The combined strategy has 275,377 reachable states and one DFS back edge. Every Black choice is legal and every White reply is covered. Each exit is either a Black terminal victory or a reset position where Black can avoid defeat according to WDL. Staying within the cycle reaches a draw by repetition or clock. A cycle can establish nonloss this way and is forbidden for all win claims.

## Reproduction

From the repository root run `bash proving-c4/q29/verify.sh` with xz, a C++23 compiler, Rust 2024 toolchain, curl and SHA-256 utilities. The script fetches 516 fingerprinted files (22,276,549,440 bytes) from [Lichess antichess tables](https://tablebase.lichess.ovh/tables/antichess/) into a temporary directory. To reuse a local cache run `ANTICHESS_TABLES=/absolute/path/to/tables bash proving-c4/q29/verify.sh`. No table data is bundled.

The native DFPN and transposition search supplied the moves. The separate C++ square-array checker replays the opening, regenerates legal moves including forced captures and non-royal kings, and consumes a deterministic stream for each covered reply. Each newly visited nonterminal position has one line with either Black's UCI move, a dash for all White replies in sorted UCI order, or an asterisk for a WDL exit. A repeated board refers to the initial occurrence. Only the .hold stream may point to an unfinished state. Wins have no back edges, no repetition path and no quiet path reaching 100 plies. The package delineates the first move by filename, and states and heights in results.csv start immediately after that move.

The separate Rust probe checks all 49,754 distinct (required result, FEN) rows. All table exits immediately follow a pawn move or capture with a fresh clock. The Black-relative values comprise 32,223 Win, 17,528 Draw and three BlessedLoss. A blessed loss is saved by the 100-ply clock and is accepted only for nonloss. Results depend on those exact file versions and this draw convention. No originality claim is made.
