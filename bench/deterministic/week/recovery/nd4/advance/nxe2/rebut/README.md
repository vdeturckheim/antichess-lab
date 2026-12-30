# White has two wins after 9...Rb8

Continue [the previous line](../followup/) with **7...Nf6 8.Rxg1 Ng8 9.Qxc7**. Of 18 legal Black replies, 17 now have verified White wins. **9...Bh3 remains open**. The result is conditional on the earlier moves and leaves 6.Qxe8 and 1.c4 open.

## Three trials

1. **9...Rb8** loses after either 10.Qxc8 or 10.Qxe7. Independent full-history replay gives 7,335 distinct states and 76 plies for Qxc8, versus 10,127 states and 102 plies for Qxe7. Both strategies answer 10...Rxb2 with 11.Qxf8. Splitting the Rxd2 and Rxb1 continuations and searching to three-piece endings gave two complete certificates. The first two rows of [manifest](manifest) intentionally repeat the prefix. Each verifier starts a new run for the second strategy.
2. After **9...Bh3 10.gxh3**, White wins against nine of 14 Black replies. The two large trees share a position. After 10...a5 11.Rxg7 Bxg7 12.Qxa5 Bxb2 13.Qxa8 Bxc1 14.Qxg8 and 10...Rb8 11.Rxg7 Bxg7 12.Qxa7 Bxb2 13.Qxb8 Bxc1 14.Qxg8, the same board is reached. Reusing the continuation and verifying each prefix individually yielded both wins. The remaining replies are **10...a6, ...g5, ...h6, ...Nf6 and ...Nh6**.
3. Against **10...Nh6** a partial strategy reached one unresolved [ten-piece position](tip). A four-piece cutoff, six-piece pruning, profile 14 and scale 0 exhausted 47.2 million slots without an extractable strategy. The [raw log](unresolved.log) records an unsuccessful search. The tip carries no sign and is only a research target.

## Independent checks

From the repository root on Linux, use zstd and the White DAG verifiers. The first replay checks the preceding certificates. The second checks these 11 new proofs and counts the remaining replies by generating legal antichess moves at each frontier.

```bash
week=bench/deterministic/week
d=$week/recovery/nd4/advance/nxe2/rebut
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/../followup/replay.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white"
```

[sign.tsv](sign.tsv) contains each history, outcome, unfolded size, distinct states, White choices and maximum plies. The rook and bishop CSVs record selected split searches with matching job arguments in [the original format](../). They exclude later guided search and replay. [guide.tsv](guide.tsv) records the four table-guided completions by manifest row using the [previous column order](../followup/).

To rebuild the streams from the saved move plans, supply local three- and four-piece antichess WDL and DTZ tables. Replay itself needs no tables.

```bash
export WDL=/path/to/local/antichess/tables
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/regenerate.sh" "$t/pilot"
```
