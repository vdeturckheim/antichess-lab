# 18.Bc8 against the last knight defense

After [17.Bxa6 Nf6](../bxa6/), **18.Bc8 forces Kxc8**. White's **19.Nh3** has a verified win against 14 of 18 Black replies. In the four remaining branches, the selected continuation for White leaves one Black reply open in each. The same counts apply to 15...a5 and 15...a6. Both complete histories were replayed.

| Black's 19th | White's 20th | Replies with a White win | Remaining 20th |
|---|---|---:|---|
| Ng8 | h5 | 12 / 13 | e5 |
| Ng4 | fxg4 | 12 / 13 | e5 |
| Ne4 | fxe4 | 12 / 13 | e5 |
| Ne8 | Ng5 | 16 / 17 | Nf6 |

These are [direct counts](counts) of verified answers. The [open histories](open) include the four parents and their four children. The wins cover 66 of 74 **nested** questions. They do not prove 19.Nh3. One opportunity for shared search comes after 19...Ng4 20.fxg4 e5 and 19...Ne4 20.fxe4 e5. Playing 21.Rh2 f5 22.gxf5 e6 or 21.Rh2 f5 22.exf5 e6 reaches the same board and clock. Replay checks this equality. Each history would still require verification, and 21.Rh2 has other unresolved defenses.

Nine other White 19th moves are proven Black wins. These are Rb1, Bb2, Ba3, Ke2, Kd3, Kc3, Kc2, Kd1 and Ke1. Their [compact proofs](sign.tsv) start with Black to move, so a positive sign there favors Black. The White wins in the table start after a Black move, with White to move. This selection of counterexamples does not exhaust White's alternatives.

## A case for switching cutoff

At **19...Ng4 20.fxg4 f6**, a three-piece handoff failed to find a strategy at 30 million slots, and again at 129 million. At the same 30 million slots, a four-piece handoff found a plan in 3.49 seconds. Completion took another 45.40 seconds. Array and bitboard replay took 2.28 and 6.93 seconds, totaling **58.10 seconds** through verification. The proof uses 2,118,472 states, 1,339,296 White decisions and at most 182 further plies. It starts 21.a3.

The [planner trials](cutoff.tsv) used profile 14, scale 4 and table pruning through five pieces in every case. The other [six graph proofs](pilots.tsv) use a three-piece handoff. This complements the [earlier pair](../bxa6/) where three pieces gave smaller, faster proofs. A useful fallback is to switch handoff if a planner repeatedly exhausts its budget. A plan still requires full verification.

The [43 compact runs](search.tsv) expanded 122,765,656 positions in 33.56 seconds of summed wall time, with 593,920 KiB peak RSS on a shared GB10 CPU. These are the runs used for this package. They exclude compilation, exploratory searches, verification and the [separately timed graph runs](times.tsv).

## Reproduce on Linux

The first command after the builds checks all 175 compact proofs and seven graphs from each opening and recomputes the table using legal move generation. The second reproduces the compact searches and compares both statistics and proof bytes. Neither needs a GPU or external data.

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/c6/bc8
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/white" "$t/bin" "$t/test"
bash "$d/search.sh" "$t/bin" "$t/cold"
```

For optional graph generation set `WDL` to the colon-separated directories containing local antichess WDL and DTZ files as described by the [pilot](../../../../../recovery/strike/ten-g3/pilot/). Coverage differences can change the plans. The comparison checks planner outcomes and counters. Regeneration checks every plan and final move stream.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/full"
bash "$d/compare.sh" "$t/full" "$t/comparison"
bash "$d/regenerate.sh" "$t/full" "$t/graphs"
```
