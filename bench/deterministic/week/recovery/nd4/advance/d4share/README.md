# Sharing a partial Black strategy after 4.Bxg5

**The position remains open.** Reusing continuations from two move orders reduced the search queue from **487 to 140 distinct full FENs**. Two later certificates passed at four histories, leaving 138 queued positions. The subsequent GPU pass left **134**. The change measures the outstanding work in one selected strategy. It does not establish a speedup, rule out an alternative or predict the time to solve [2.d4](../).

In antichess, play **1.c4 Nc6 2.d4 Nxd4 3.Qxd4 g5 4.Bxg5 a6**. The queen and bishop captures can occur in either order.

| Order | Continuation |
|---|---|
| Queen first | 5.Qxd7 Kxd7 6.Bxe7 Nxe7 |
| Bishop first | 5.Bxe7 Nxe7 6.Qxd7 Kxd7 |

Both histories lead to the same position, including the side to move and clocks.

```text
r1bq1b1r/1ppknp1p/p7/8/2P5/8/PP2PPPP/RN2KBNR w - - 0 7
```

A smaller unresolved set after one White move need not imply a smaller set after another. In the frozen sample, 7.Kd2 left 248 open histories in the queen-first route but only 32 in the bishop-first route. After 7.f3 those counts were 1 and 13. We kept different Black plans for these two White moves.

## What we compared

The [program](weave.cpp) keeps every legal White reply and one nominated Black move at each expanded decision. At the shared position it descends through matching moves. When two Black proposals differ, it takes the continuation with fewer unresolved histories, breaking ties in favor of the bishop-first proposal. It prefers a supported continuation over an entirely unexpanded node. It then replays the resulting strategy under **each** original history. Every finite sibling must independently check as a win for Black.

| Strategy | Queen-first gaps | Bishop-first gaps | Other gaps | Total gaps | Distinct FENs |
|---|---:|---:|---:|---:|---:|
| Original | 385 | 105 | 75 | 565 | 487 |
| Queen-first plan on both | 385 | 385 | 75 | 845 | 433 |
| Bishop-first plan on both | 105 | 105 | 75 | 285 | 162 |
| Choose at each decision | 83 | 83 | 75 | 241 | 140 |

The 75 other histories stay outside this transplant. The two remaining lines are **5.Bxe7 Nxe7 6.Qxh8 Ng8** and **5.Qxh8 c5 6.Bxe7 Kxe7**. The [summary](summary.tsv) counts finite witnesses and replay nodes, and [cuts.tsv](cuts.tsv) records unresolved histories. The mixed strategy has 2,073 finite sibling proofs with 985,994 replay nodes. These counts include duplicated subtrees and say nothing about the difficulty of an open leaf.

The sample uses worker C's wave 44 proposal graph and a later consistent copy of its strategy book. Rechecking that graph against the copy gave 565 gaps, compared with 571 recorded by the original wave. We exported the selected policy as [paths and attempt counts](paths.zst), [open histories](gaps.zst) and [finite siblings](support.tsv.zst). None of the four comparisons adds search results to that snapshot.

## Reproduce without a GPU or tables

From the repository root on Linux with C++23, Bash, Zstandard and the [week build dependencies](../../../../)

```bash
week=bench/deterministic/week
p=$week/recovery/nd4/advance/d4share
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$p/replay.sh" "$t/bin" "$t/check"
bash "$p/test.sh" "$t/check" "$t/negative"
zstd -qdc "$p/additions.tsv.zst" >"$t/additions.tsv"
bash "$p/attach.sh" "$t/bin" "$t/check" "$t/additions.tsv" "$t/updated"
```

The replay rebuilds each proposed strategy in its own fresh book, checks the exact gaps with a zero-search repair and compares the recorded counts. The negative tests remove a required sibling and give one history contradictory roles. Both must fail.

The [two later Black wins](additions.tsv.zst) have 4,291 and 29,246 nodes. Both pass on both prefixes. The expected final line is `OPEN 2 4 237 138`, with tab-separated counts for submitted certificates, verified hits after transfer, remaining histories and distinct FENs. Full FEN equality only schedules work. The book accepts a transfer only after replay against the target history, including repetition and move-clock checks.

For a new batch, search the histories in `$t/updated/queue`. Pass [attach.sh](attach.sh) a cumulative TSV containing at most one complete certificate per exact gap in `$t/check/mixed/gaps`. The output is always a new directory. A complete `verdict.gz`, if produced, is for **4.Bxg5** only. The [parent assembler](../finish.sh) still needs the other White captures.

## Four GPU workers on the remaining 138 positions

We assigned one representative of each board to one worker, in round-robin order. With counter128 and a 48-million-slot cap per position, the workers recorded 720,202,924 expansions. The slowest scout call took 44.78 seconds on shared hardware. Two workers found two verified Black wins apiece. One transferred to a second history. This reduced the frozen strategy's outstanding work from 237 to 232 histories, or **138 to 134** distinct full FENs. Other search strategies can have different counts.

```bash
bash "$p/gpu/replay.sh" "$t/bin" "$t/check" "$t/extended"
```

The second attachment gives `OPEN 6 9 232 134`. Replay reconstructs the input queue and tests the four extensions under every applicable prefix. To rerun discovery with the [resident GPU service](../../../../gpu/), set `owner` to the service directory and `rank` to 0, 1, 2 or 3 on separate workers.

```bash
bash "$p/sample.sh" "$t/bin" "$owner" "$t/sample" "$rank"
```

### Comparing a different snapshot

For an existing Linux deployment, the optional [freezer](freeze.sh) needs the SQLite CLI, development headers, a completed graph checkpoint and its matching strategy library. Set `SQLITE_INCLUDE` if necessary. The script uses SQLite's backup API and runs the extractor against the copy. A snapshot with different Black moves can lack one of the two required paths. In that case comparison fails instead of inferring coverage.

```bash
bash "$p/freeze.sh" "$t/bin" "$book" "$graph" "$t/snapshot"
bash "$p/replay.sh" "$t/bin" "$t/comparison" "$t/snapshot/selected"
```
