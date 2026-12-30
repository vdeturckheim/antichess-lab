# Screening the remaining White moves after 16...d5

The [first countersearch](../) refuted 17 of 34 legal White moves. We assigned the remaining 17 to four workers by their sorted full histories, with ranks A through D numbered 0 through 3. For each candidate we tried a Black win at 36.6 million slots. We then enumerated **every legal Black reply** and tried both a White proof at 2.9 million slots and a Black proof at 1.7 million slots.

The 593 independent CPU jobs made 1,249,529,892 reported expansions. Search and extraction times sum to 185.772 seconds across the concurrent jobs. This excludes compilation, verification and joining. The two replay programs accepted **149 White wins in 288 reply positions**, totaling 27,407 expanded proof nodes. **139 positions stayed unresolved** at these budgets. No candidate here had a verified White win against every Black reply.

| Candidate | Legal Black replies | White wins | Still open |
|---|---:|---:|---:|
| 17.Kc2 | 19 | 16 | 3 |
| 17.b3 | 1 | 0 | 1 |
| 17.b4 | 2 | 1 | 1 |

The 17.Kc2 obstacles are **...Na7, ...Nb8 and ...Nd8**. Both pawn pushes have the same remaining obstacle. After 17.b3 axb3 and 17.b4 axb3 en passant, White reaches exactly the same board with the quiet clock reset. The full histories need separate proof checks. This is an opportunity to reuse work, independent of whether the outcome favors White or Black.

## Reproduce

With the binaries from [the worker build](../../), run from the repository root.

```sh
d=bench/deterministic/week/b6
w=$PWD/build/week-check
bash "$d/verify-duel.sh" "$w"
# Each worker uses a distinct rank and a new output directory.
rank=0
JOBS=3 bash "$d/duel.sh" "$w" "$rank" "trial-$rank"
```

Each rank directory has the assigned White moves in `mine`, all legal continuations in `answers`, replayable proofs in `combined.tsv.gz`, replay outcomes in `signs`, and unaggregated search statistics in `raw.csv`. The CSV fields are key, expansions, slots used, extracted certificates, unresolved frontier size and seconds. The row order follows the bytewise sort of move suffix and target color, black before white on the same history. The `report` columns are the candidate, sign after White plays, Black reply count, White wins, Black wins and unresolved replies. Zero means unknown. Reports refer to this batch only.
