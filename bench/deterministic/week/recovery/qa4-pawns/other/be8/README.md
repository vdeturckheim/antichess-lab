# White avoids defeat after 14...Ng4

**15.Nb5 rules out 14...Ng4 as a forced Black win.** This is the [12.b4 branch of the 7.Kxe2 experiment](../). The result concerns the following position, with White to play.

```text
1.c4 Nc6 2.Qa4 d5 3.Qxc6 bxc6 4.cxd5 Qxd5 5.g4 Bxg4
6.b3 Bxe2 7.Kxe2 Qxb3 8.axb3 Rc8 9.Rxa7 Ra8 10.Rxc7 Kd7
11.Rxc6 Kxc6 12.b4 Ra5 13.bxa5 Nf6 14.Na3 Ng4

5b1r/4pppp/2k5/P7/6n1/N7/3PKP1P/2B2BNR w - - 3 15
```

White has the following strategy.

| White plays | Black can stay on the line with | Other Black moves |
|---|---|---|
| 15.Nb5 | Nxf2 | Kxb5 and Nxh2 both lose |
| 16.Kxf2 | Kxb5 | Forced |
| 17.Bxb5 | e6 | Eight other moves lose |
| 18.Ba3 | Bxa3 | Forced |
| 19.Be8 | Rxe8 | Forced, covered by the safety strategy |

All ten deviations lead to verified wins for White. On the main continuation, the two independent verifiers agree that White can avoid losing. A repetition or a clock draw is compatible with that conclusion. A White win and a draw are still possible. This eliminates one Black plan even though 19.Bf1, the other previously unresolved choice, was never needed.

## Evidence and implications

The [policy](policy.zst) starts immediately after 19.Be8. Each checker reached 55,128,904 states up to its allowed symmetries, 36,821,898 White choices, 187,106,253 Black moves and 1,163,347 White-winning terminals. Both rule engines check every Black move and reject any reachable Black-winning terminal. Neither uses table lookups during replay.

The [earlier screen](early.sh) proved White wins against 10 of 29 Black choices after 12.b4, 4 of 18 after 13.bxa5 and 11 of 22 after 14.Na3. Adding the safety result rules out **12 of 22** Black choices at move 14. Ten remain unclassified here. The parents, including 2.Qa4 and 1.c4, remain open.

## Replay from the repository root

Use the [week build](../../../../), C++23 and zstd on Linux. Allow at least 10 GiB free for the concurrent policy checks.

```bash
d=bench/deterministic/week/recovery/qa4-pawns/other/be8
t=$(mktemp -d)
bash "$d/replay.sh" "$week_bin" "$t/check"
```

[deviations.cpp](../../../../bridge/deviations.cpp) is compiled against each move generator. Both reconstruct the full opening history and independently list every Black alternative along the main line. The replay compares these lists with the exact White-win witnesses. It checks the earlier screen separately, then runs both policy checkers from the endpoint.

## Discovery

To regenerate the split searches, run `bash "$d/survey.sh" "$week_bin" "$rank" "$owner" "$t/late-$rank"` and the same command with `early.sh` and a new directory for ranks 0 through 3, using each worker's CUDA service. The fourth early batch included a later root twice because a longer split reached it first. We retained the first complete witness for that history and reran both checkers. The archived early files only contain direct results for the 69 candidates.

The [pilot](../../../strike/ten-g3/pilot/) ran on one GB10 with PILOT_SIDE=white, PILOT_SIGN=-1, PILOT_PRUNE=6 and WDL_PIECES=6. The seed used four-piece exits, 62 million slots, profile 13, scale 6 and weight 8. The first proposal hit its 51-million-state budget. Reusing its seed and partial byte stream under an 84-million-state limit completed the proposal after processing 53,983,879 states. The generator skips enqueuing positions where White has already given away every piece. The independent checks include those terminals. [Per-process timings](times.tsv) include the exhausted run.
