# One queen move beats three king moves

After **1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2 6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5**, this experiment established Black wins against **18 of 21** White moves. The [subsequent 9...e5 proof](../../../../gpu/narrow/) raises that total to 19. The [completed 9.Ne2 Qc7 proof](../../../../gpu/narrow/exchange/be6/) brings the count to 20 and resolves 10.f4 below. This extends the [previous 15 wins](../). The common reply **9...Qc7** refutes three more choices. In particular, [the earlier 9.Kd3 b5 investigation](../kd3/) left deep unresolved promotions. Black can avoid that problem entirely.

| White choice | Black's verified wins against the legal tenth moves after 9...Qc7 | Outstanding responses |
|---|---:|---|
| 9.Kd1 | 20/20 | None |
| 9.Kd3 | 20/20 | None |
| 9.Ke1 | 18/18 | None |
| 9.Na3 | 21/22 | 10.Kc3 |
| 9.Kc3 | 19/21 | 10.Na3, 10.Kb4 |
| 9.Ne2 | 21/22 | 10.f4 |

The [three complete strategies](wins) have 2,894, 3,662 and 2,666 distinct states respectively in the first three rows above. Each has a maximum length of 32 plies. A verified win covers every White answer, including any legal king sacrifice. The final three rows refer specifically to 9...Qc7.

## Which positions still matter?

* **9.Na3 Qc7 10.Kc3** and **9.Kc3 Qc7 10.Na3** arrive at the same position, including the halfmove clock. The second history is already under investigation in the [10.Na3 study](../../joint/kc3/). A new strategy must still replay under each history.
* **9.Kc3 Qc7 10.Kb4** is the other king sacrifice in that study.
* **9.Ne2 Qc7 10.f4** forces **10...Qxf4**. Black wins against **11.Nxf4** in 37 states. **11.exf4** is outstanding. In contrast, 10.g3 is a checked Black win in 24,260 states.

These four open responses give three distinct positions. This is a count for one Black move selected on move nine. It gives no opening win probability and no bound on remaining search effort.

## Reproduce on Linux

Use the [week build](../../../../) and the [White verifier build](../../../../recovery/pawn/nh4/). From the repository root run

```bash
week=bench/deterministic/week
p=$week/alternatives/bc6/pawn/qc7
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$p/../replay.sh" "$t/bin" "$t/white" "$t/previous"
bash "$p/replay.sh" "$t/bin" "$t/check"
```

The [replay](replay.sh) enumerates all 123 legal tenth moves. The array and bitboard checkers independently consume the 118 GPU certificates (22,512 tree nodes) and both CPU strategies. The script then assembles the results by complete history, checks the joined strategies twice and compares the remaining moves with the recorded keys. A run of the second script on one shared GB10 took 0.37 seconds with 10,240 KiB peak RSS. Verification needs no table files or GPU.

## Search measurements

Each of four ranks screened the remaining ninth moves, including other Black replies, then searched each White response to unresolved defenses. We retained the rows after 9...Qc7. The [discovery script](search.sh) also tests a further level under unresolved White responses. No result at that last level is needed to certify the three new Black wins.

With a resident [CUDA worker](../../../../gpu/) run one rank per machine with its own owner directory and a fresh output path.

```bash
bash "$p/search.sh" "$week_bin" "$owner" "$rank" "$new_directory"
```

The four rank directories contain opening histories, compressed certificates, [scout records](../../overlap/#discovery-records) for the selected reply and timing rows for the entire response batch. On the first repeat all 118 trees were byte-identical and all 123 signs matched. Three histories differed in column 8, the cumulative expansion counter. We retain both `requests.tsv` and `repeat.tsv`. The script requires matching positions, signs and full certificates. Ranks 1 and 2 also contain the [pilot](../../../../recovery/strike/ten-g3/pilot/) records, signs and move streams for the two CPU wins. Search used local endgame tables and did not include their contents in the published certificates.
