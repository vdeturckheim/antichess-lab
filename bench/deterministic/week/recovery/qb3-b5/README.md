# Black wins against 17 of 19 fifth moves in two opening histories

After **1.c4 Nc6 2.Qb3 b5 3.Qxb5 Nb4 4.Qxd7 Qxd7**, two White moves are still open, **5.Na3 and 5.Nc3**. The same counts hold after **2.Qa4 b5 3.Qxb5**. Both full histories passed independent replay. The [earlier audit](../next16/) covers the other White choices at moves three and four. A complete Black strategy against the two knight moves could therefore settle both 2.Qb3 and 2.Qa4. Neither is settled yet.

The new results below supplement the original 13 verified fifth moves. The sizes are per history and count distinct states in the assembled strategy.

| White fifth move | First Black move | States | Further plies |
|---|---|---:|---:|
| 5.g4 | Nxa2 | 6,810 | 50 |
| 5.f4 | Nxa2 | 1,853 | 38 |
| 5.d4 | Qxd4 | 3,637 | 46 |
| 5.a4 | Qxd2 | 457 | 28 |

### The king recapture has a different pair of open moves

[4...Kxd7](king/) also covers 17 of 19. The two defenses cannot be combined because Black must choose before seeing White's fifth move. Both still need 5.Nc3. The king plan proves 5.Na3 and still needs 5.a4. See the [5.Nc3 follow-up](sixth/) and [5.a4 promotion screen](promotions/) for the remaining positions. The [3...Na5 alternative](third/na5/) remains open.

## Which alternatives survive?

[Seven other third moves](third/) allow a verified White win. The remaining alternatives to 3...Nb4 are unresolved. In the 4...Qxd7 plan, a [survey of 1,549 ninth moves](ninth/) contains 754 Black and 27 White wins. Only two of 617 checked trees from [a similar 2.Qc2 line](qc2/) survived the changed pawn structure. An exact match in another move order leaves three open histories under 9.c5.

## What the two open branches have in common

```text
5.Na3 Nxa2 6.Rxa2 Qxd2 7.Kxd2 Bh3   8.Nxh3 or 8.gxh3
5.Nc3 Nxa2 6.Nxa2 Qxd2 7.Kxd2 Bh3   8.Nxh3 or 8.gxh3
```

For this plan the assembler needs [four more Black wins](keys) per history. A different Black move can avoid those obligations. In an [earlier-move screen](earlier/), 37 of 52 Black choices allowed at least one verified White win. That experiment covered 1,094 replies, with 513 Black wins, 67 White wins and 514 unknowns. It includes alternatives at 7.Kxd2 and the separate knight capture on move four. No candidate in that screen had a full set of Black wins.

## Reproduce on Linux

Using the [week build](../../) and zstd, run from the repository root.

```bash
week=bench/deterministic/week
d=$week/recovery/qb3-b5
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/checked"
bash "$d/earlier/replay.sh" "$t/bin" "$t/other"
```

The [initial trial](initial) left seven histories. The earlier audit supplies the 4.Qxb4 win. For the other six we considered all 13 Black captures and all 63 White replies to those captures. Each worker took every fourth sorted history. CPU split produced 54 complete wins and 17 gaps from the remaining nine searches. The GPU found 51 wins, all among the CPU results. The check regenerates the assignment, verifies the two sets of trees separately, keeps the first instance of each exact key, changes the prefix and replays every retained proof again. It then rebuilds the four earlier wins and checks both the parent streams and the exact remaining histories.

To repeat the search with a live CUDA service, use `bash "$d/survey.sh" "$t/bin" "$rank" "$t/probe-$rank" "$owner"` for each rank from 0 to 3. Substitute `earlier/survey.sh` for the second experiment. The numbered directories include input histories and counts in `stats`, CPU records in `cpu.csv`, GPU budgets and timing in `rounds.tsv`, per-position GPU scores, and compressed witnesses. Ranks 1 and 2 first stopped at an empty proof file. We retained the partial logs as `first-attempt.csv`, fixed the wrapper to require recorded gaps in that case and resumed at those jobs. No failure received a game value.

See the [six-mode timing test](race/) for time to replayed results, including the new single-process CPU implementation.
