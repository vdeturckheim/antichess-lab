# 29.Rh7 forces a favorable six-piece ending

**The [terminal strategy](finite/) now proves the White win independently of table files.** See the [full parent check](../../assemble/) for the result after 25...h5.

## Earlier conditional win after 28...Kg6

This strategy reaches a
winning entry in the antichess tablebases against every legal Black
reply. The evidence here depends on the tablebase values. A separate
terminal certificate would have to show how to win from those entries.

Follow the [king promotion line](../../README.md) through **25.axb8=K
h5 26.g4 hxg4 27.h3 gxh3 28.Rxh3 Kg6**. The promoted king is on b8.
Kings in antichess can be captured like any other piece.

```text
8   . K . . . . . .
7   . . . . . . . .
6   . . . . . . k .
5   . . . . p . p .
4   . N . . . . . .
3   . . . . P . . R
2   . . . . . . . .
1   . . . . . . N .
    a b c d e f g h   White to play

1K6/8/6k1/4p1p1/1N6/4P2R/8/6N1 w - - 1 29
```

**29.Rh7 Kxh7 30.Kc7** gives up the rook for a tempo. Black must
capture it. White then meets all seven legal replies with a king move.
The [rook comparison](../rook29/) found the entry. Searching for short
continuations on each reply helped avoid long promotion races and
limited the number of tablebase positions requiring further work.

| Black reply | White move | First-visit paths | All exit paths |
|---|---|---:|---:|
| 30...e4 | 31.Kd6 | 47 | 86 |
| 30...g4 | 31.Kd6 | 12 | 12 |
| 30...Kg6 | 31.Kd6 | 16 | 16 |
| 30...Kg7 | 31.Kd7 | 127 | 451 |
| 30...Kg8 | 31.Kd6 | 12 | 12 |
| 30...Kh6 | 31.Kd7 | 119 | 296 |
| 30...Kh8 | 31.Kd6 | 8 | 8 |
| **Total** | | **341** | **881** |

## Why the smaller list fails

A search that stops at a previously visited position can omit a White
decision entirely when every continuation rejoins another branch.
Both rules engines reject [the 341-path list](omissions.zst) in a
negative test. The bitboard program reports the [first missing
decision](missing). We retained the White choices before merging the
branches and expanded every legal Black reply through each
transposition. This produced [881 complete histories](paths.zst).
Reusing a certificate for equivalent positions may reduce the actual
work as long as the full histories pass replay.

For each prefix the [bitboard program](emit.cpp) reconstructs White's
choices by board and side to move, then regenerates every path. The
[mailbox program](check.cpp) checks the ordered list directly and
replays each history from the opening. Both reject invalid moves or
incomplete defenses and apply draw checks. They agree on [2,250
prefixes](result), 511 distinct positions, 1,049 White decisions and
1,200 Black moves. The longest path from 28...Kg6 takes 18 plies.

Each path ends at a capture with exactly six pieces and a reset quiet
clock. There are 729 paths ending in a loss for Black to move and 152
ending in a win for White to move. Both programs use the **same Rust
WDL probe**. A missing file, draw or cursed outcome fails the test.

## How far this advances 1.c4

Two move orders after **1.c4 Nc6 2.b4** lead to the shared position.

* **8...b5 9.cxb5 Ba6 10.bxa6 c5 11.Kc3**
* **8...c5 9.Kc3 b5 10.cxb5 Ba6 11.bxa6**

Both continue **11...e5 12.Na3 Qg5 13.g3 Qxe3 14.fxe3**, then follow
[16...Ne7](../../../../) through **18.Ng1 Kg8 19.a7 Kf7 20.Kc4**.
The script also checks the 881 paths with **13...Qxg3 14.fxg3** on
both routes. That extra test covers this strategy from 28...Kg6.

With complete terminal certificates and a checked join, 28...Kg6 would
supply the tenth of ten replies to 28.Rxh3 on each original route.
The other nine have [four early proofs](../../sign.tsv) and separate
proofs for [g4](../../g4/), [Kf6](../../kf6/reunion/), [Kf8](../../kf8/),
[Kg7](../../kg7/) and [Kg8](../../kg8/). Both Black captures on moves
26 and 27 are compulsory. This would settle **25...h5**.

Then **25.axb8=K** would cover **two of twelve** Black replies,
...Ke6 and ...h5. The [ten other defenses](remaining) are ...e4, ...g4,
...h6, ...Ke7, ...Ke8, ...Kf6, ...Kf8, ...Kg6, ...Kg7 and ...Kg8.
Completing that promotion would answer 24...Rb8 after 23...Bb4
24.Nxb4. The [parallel 23...Bxa3 24.Nxa3 Rb8 branch](../../../)
has the other knight placement and needs a separate solution.
None of these counts is an estimate of the chance that 1.c4 wins.

## Reproduce the checks

Use Bash on Linux, C++23, Cargo, zstd and GNU coreutils, with the
[14 local WDL files](tables) from the [antichess tablebase
collection](https://tablebase.lichess.ovh/tables/antichess/).
No GPU is needed.

```bash
d=bench/deterministic/week/alternatives/bc6/overlap/ne7/king/h5/kg6/rh7
t=$(mktemp -d)
export WDL=/absolute/path/to/antichess/tables
bash "$d/replay.sh" "$t/replay"
```

The script checks the three sets of legal replies after moves 25,
28 and 30, the compulsory captures, and the recorded signatures of
the older proofs on the original two histories. It checks the new
conditional strategy on all four histories. Set `GUIDE_LIB` to reuse
a prebuilt `libleaf_guide.a`. Set `WHITE_DAG_BIN` to the absolute
directory containing `verify` and `verifybits` to additionally replay
the five older streams (25...Ke6 and four 28th moves) on all four
histories. The [measured run](times.tsv) included those extra checks
with a prebuilt Rust library and both C++ verifiers on a GB10 CPU.
For the other five complete 28th-move proofs use their own replay
scripts.
