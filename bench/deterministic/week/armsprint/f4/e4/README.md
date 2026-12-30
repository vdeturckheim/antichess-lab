# A rook sacrifice after 3.f4 and 6.e4

The full game prefix in `root` is

    1.c4 b5 2.cxb5 d6 3.f4 g5 4.fxg5 Nc6 5.bxc6 e6 6.e4 Qxg5
    7.Qg4 Qxd2 8.Kxd2 Ba6 9.Bxa6 Rc8 10.Bxc8 Nh6 11.Bxe6 fxe6
    12.Qxe6 Nf5 13.Qxf5

**White wins against nine of the 13 legal Black choices.** The remaining
13...d5, 13...Kd7, 13...h6 and 13...Rg8 are open in this package.
The exact histories are in `open13`. No result for 6.e4 or 3.f4 follows.

## 13...Rg8

Black wins against 14.Qxf8. The only other capture is 14.Qxh7. Both
14...Rxg2 and 15.Qxc7 are then forced. Three captures are available.

| Black move | Verified result |
|---|---|
| 15...Rxh2 | White wins by 16.Qxd6. The proof has 44,905 states. |
| 15...Rxd2 | White wins by 16.Qxd6. The proof has 4,083,923 states. |
| 15...Rxg1 | Black wins after 16.Qxa7 and 16.Rxg1. Only 16.Qxd6 remains. |

The apparent progress after 15...Rxd2 is misleading. Following 16.Qxd6
Bxd6 17.Nxd2 Bxh2 18.Rxh2 a5, Black wins against 24 of 25 moves.
The remaining 19.a3 is the one White needs. The strategy rooted at
16.Qxd6 defeats every legal Black move there.

The next search target under 15...Rxg1 is 16.Qxd6 Rxh1 17.Qxf8 Rxc1.
Black wins after 18.Qxe8. The alternative 18.Kxc1 Kxf8 leaves Black a
king and one pawn, and White has 14 moves. Only 19.b4 is covered for
Black. These results leave both the move 16.Qxd6 and the plan open.

The comparison branch 13...d5 14.Qxf8 Rxf8 15.exd5 Ke7 has verified
Black wins against 9 of 21 legal White moves. Splitting it directly at
64.6 million slots left 12 holes.

## Offline replay

Start with the week CPU tools and the White verifier variant built by
[nh4/build.sh](../../../recovery/pawn/nh4/build.sh). The first argument
to that build script must contain the week job tools under `jobs/`.
From this directory use fresh output folders.

```bash
bash ../../../recovery/pawn/nh4/build.sh "$WEEK_BIN" /tmp/e4-white
bash replay.sh "$WEEK_BIN" /tmp/e4-white /tmp/e4-run
```

Replay requires Bash, zstd and the native tools. Both independent checkers
start from the full histories. No table files are needed. The recorded
`replay.time` used `WHITE_BITS` set to the White
[forward verifier](../../../bridge/forward/). Its fields are elapsed
seconds, user seconds, peak KiB and exit status. The standard bitboard
verifier also passed every archived stream during generation.

* `trees.zst` and `other.zst` contain Black and White JSON certificates.
  The latter include the chosen White capture above the solver output for
  13...Be7 and 13...Bh6. Their signs give history, result relative to the
  mover and unfolded visits. `timing.tsv` records the producing runs of the
  [prefix-aware splitter](../../../routes/merge/nf3/next/). Search used no
  tablebase, with the parameters on each row.
* `groups` lists the tested histories with White to play. Replay generates
  every legal move there. `signed` contains 42 checked Black wins.
  `uncovered` lists 31 replies without a Black proof in that selection.
  Some are verified White wins. Groups are nested and cannot be added as
  independent opening choices.
* `1.zst` through `3.zst` are complete White move streams at 13...Bg7,
  15...Rxh2 16.Qxd6 and 15...Rxd2 16.Qxd6. `white.sign` records the
  histories in order. The last two signs are negative because Black moves.
  Both DAG sign files add distinct states, decisions and longest path in
  plies. `white.tsv` measures the [pilot](../../../recovery/strike/ten-g3/pilot/)
  with Black or White to move, White as target, profile 14, scale 0,
  cutoff 4 and pruning through six pieces. The completion allowance was
  45 million steps at reset depth 14. Full seconds there cover completion
  and both generation checks after the pilot.

These measurements describe the retained certificates. Exploratory
runs and failed searches are outside their timing scope.
