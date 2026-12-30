# A second look after the forced capture

White has a verified answer to **25...h6** after [21.Rh2 f5](../). The successful strategy has 4,036,975 states, 2,614,099 White choices and at most 192 further plies. The [two unresolved replies](open) to 25.Bxf8 are **25...Kb8** and **25...Kb7**.

The common line comes from either 19...Ne4 20.fxe4 e5 21.Rh2 f5 22.exf5 e6 or 19...Ng4 20.fxg4 e5 21.Rh2 f5 22.gxf5 e6. In both cases 23.fxe6 is compulsory. This package covers the same 32 roots from four full histories, combining the two knight routes with 15...a5 or 15...a6.

| After White plays | Black replies with verified White wins | Unresolved |
|---|---:|---|
| 23.fxe6 | 15 / 16 | Ba3 |
| 23...Ba3 24.Bxa3 | 11 / 12 | Rf8 |
| 24...Rf8 25.Bxf8 | 6 / 8 | Kb8, Kb7 |

The first two levels share an expensive proof. The lines 23...Kd7 24.exd7 Ba3 25.Bxa3 and 23...Ba3 24.Bxa3 Kd7 25.exd7 converge. Their [graph summaries](graph.tsv) start after the two different Kd7 moves. The other six graph proofs cover White's answers on move 26. There are also [24 compact answers](compact.tsv). These nested counts do not establish 21.Rh2 or a value for either opening.

## Why the first proof attempt failed

A winning label alone does not bound the quiet-move clock. Even selecting a sacrifice that guarantees an immediate capture can leave a long wait for the *next* reset. This occurred in two knight, bishop and king versus king endings. A third rook sacrifice led to the same problem by transposition. The unmodified array verifier rejected the first candidate with a quiet draw risk.

[lookahead.inc](lookahead.inc) adds a test during recovery. For positions with at most six men, when the opponent must make one particular capture, inspect the distance to the next reset (DTZ) *after* that capture. When the distance is at least 100 plies, the extension tries a different legal sacrifice. It requires a favorable local table label before the forced reply and a positive DTZ below 100 after it. These are move suggestions. Neither verifier uses a table.

| Proposed sacrifice | DTZ after capture | Replacement | New DTZ |
|---|---:|---|---:|
| Rf3 in two positions | 100 | Rf4 | 2 |
| Rg5 | 100 | Rh5 | 66 |

The [six plans for graph 8](pilots.tsv) used different handoff sizes for 26.Bxh6 and its six responses. The [extension to three men](../lower.cpp) proposed moves at 645 of 728 distinct exits in 1.78 seconds. Completion took 95.22 seconds to the first checkpoint, then another 65.62 seconds. The rejected draft contained 2,624,012 proposed choices. With the extension disabled, recovery reproduced it byte for byte. With the extension enabled, recovery took **15.14 s**, followed by **4.29 s** and **32.61 s** for the unchanged verifiers. [Raw timings](times.tsv) are single CPU observations on a shared GB10.

## Replay

From the checkout root on Linux, replay both complete knight histories after each a-pawn advance. The replay script verifies all eight graphs and 24 compact proofs per history without external tables or a GPU. To select one a-pawn history, pass `a7a6` or `a7a5` as the last argument.

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/c6/bc8/follow/shared
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/white" "$t/bin" "$t/replay"
```

## Optional recovery test

Set `WDL` to the local antichess table directories as in the [pilot guide](../../../../../../../recovery/strike/ten-g3/pilot/). The helper compiles separately. It keeps the original behavior unless `PILOT_DTZ_LOOKAHEAD=1` is set while reading a move stream with `PILOT_RESUME_MOVES` or `PILOT_RESUME_PREFIX`.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/test.sh" "$t/pilot" "$t/tiny"
bash "$d/repair.sh" "$t/pilot" "$t/rebuild"
```

The small test converts the isolated Rf3 suggestion into a complete, nine-state Rf4 proof. It also checks that each verifier rejects a truncated stream. The larger run starts from [saved proposal histories](h6.plan.zst) for 25...h6. It reproduces the failed checkpoint, checks the rejection, runs recovery with and without lookahead, compares the final move stream and requires both verifiers. Other local table coverage may change choices or prevent byte-identical reproduction.
