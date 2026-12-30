# From 16.Rxa6 back to 10.Kd2

**Black wins after 10.Kd2 in both capture orders below.** This settles one White move six moves earlier than the searched leaf. White's 10.Kf2 and 10.h3 remain unresolved in this line. The [fork](../fork/) and this certificate together leave **56 open histories on 25 full FENs** after 2.d4. There is no result yet for 2.d4 or 1.c4.

```text
1.c4 Nc6 2.d4 Nxd4 3.Qxd4 g5 4.Bxg5 a6
5.Qxd7 Kxd7 6.Bxe7 Nxe7   or   5.Bxe7 Nxe7 6.Qxd7 Kxd7
7.b3 Rg8 8.g3 Rxg3 9.fxg3 Bh6 10.Kd2 Bxd2 11.Nxd2 Nd5
12.cxd5 Ke6 13.dxe6 Qxd2 14.exf7 Qxa2 15.Rxa2 h5 16.Rxa6 Rxa6
```

| Start | Distinct states | Black choices | Maximum further plies | Unfolded nodes |
|---|---:|---:|---:|---:|
| [16.Rxa6](wins) | 531,850 | 290,463 | 142 | 12,704,598,732,889,944 |
| [10.Kd2](parents.tsv) | 531,862 | 290,469 | 154 | 12,704,598,732,800,128 |

Each row gives the counts for one history. The alternate prefix passed separately. During composition the [joiner](../../../../../bridge/join.cpp) can pick a shorter continuation from a checked sibling at a shared position. This explains how an earlier root can have a smaller unfolded size. The checks replay only Black's choices and regenerate every White response through legal terminals. No table labels enter either checker.

## A misleading near miss

A candidate with two unresolved leaves led to **16...Rxa6 17.g4 Bxg4 18.Nf3 Bxf3 19.exf3 Rc6 20.Ba6 Rxa6 21.f8=R Ra4 22.bxa4 b5 23.axb5 c5 24.bxc6 h4 25.Rg8 h3 26.Rg2 hxg2 27.c7**. White wins there. The [counterexample](prior) has 1,523,350 distinct states and depth 139. Both checkers replayed it independently. Counting gaps alone would have favored a plan containing a losing continuation. A different plan wins for Black at the earlier root.

## What the solver did

The native [pilot](../../../../strike/ten-g3/pilot/) used a five-piece cutoff. It proposed exits from the search graph, and the finisher recursively supplied moves for all of them. The [original pilot](pilot.tsv) expanded 337,667 nodes. Three [four-piece runs](budget.tsv) at 58 million slots, profiles 16, 14 and 13 at scale 6, failed to extract a winning strategy. The four-piece runs used a different table inventory. This is a case study of a useful strategy, with no controlled speedup estimate.

Set `ANTICHESS_TRACE_MISSING=1` to have the Rust guide report missing WDL or distance files once per process. A failed query can depend on another material class after a capture or promotion. The trace is advisory. In particular, some missing distance probes are harmless because the bounded search can find a reset without them.

The [first complete stream](black.tsv) took 4.57 seconds of finishing after multiple unsuccessful attempts to locate the required material classes. Regeneration with just the recorded finish tables took [3.18 s](finish.time). Array and bitboard replay of both histories took [1.33 s](verify.replay) and [1.61 s](verifybits.replay). All are individual stage times on a shared GB10. They exclude downloading, failed searches, scheduling and composition. The [White witness](white.tsv) took [31.68 s](white.time) including the pilot, completion and both checks.

## Replay without tables

On Linux, follow the [fork instructions](../fork/) through the default run. Use the tools there and build the extra DAG checkers as follows from the checkout root. The replay first audits the complete partial strategy. Only exact history matches accepted by both checkers can leave its pending list. A truncated stream must fail. Finally it builds and verifies two new streams from 10.Kd2.

```bash
week=bench/deterministic/week
d=$week/recovery/nd4/advance/joint/rook
pilot=$week/recovery/strike/ten-g3/pilot
PILOT_CACHE=1 bash "$pilot/build.sh" "$t/pilot"
bash "$d/replay.sh" "$t/bin" "$t/pilot" "$t/source" "$t/fork" "$t/checked"
```

The expected summary is `OPEN 56 23 25` for histories, boards and full FENs. Passing `$t/deeper` from [the previous strategy](../switch/) in place of `$t/fork` gives `OPEN 63 29 31`.

## Regenerate from the position

Use the [Lichess antichess table files](https://tablebase.lichess.ovh/tables/antichess/) locally. These are excluded from the repository. The script creates two exact inventories so unrelated files cannot change the search order. [The original seed](seed.sha256) included three six-piece files. The reduced [88-file seed](small.sha256) produced the identical plan in [218,973 expansions](small.log). The [507-file set](tables.sha256) reproduces the final moves. The two input directories may be the same if they hold every required file.

```bash
for list in small tables;do
    mkdir "$t/get-$list"
    cp "$week/recovery/forcing/guide/fetch.sh" "$t/get-$list/"
    cp "$d/$list.sha256" "$t/get-$list/tables.sha256"
    bash "$t/get-$list/fetch.sh" "$t/$list"
done
bash "$d/regenerate.sh" "$t/pilot" "$t/small" "$t/tables" "$t/rebuilt"
```

## Follow-up on 31 positions

[The frozen batch](batch31) predates the fork. Ranks 0–3 used their own local inventories and each ran one native pilot at a time. Thirty searches returned no plan. Number 27 produced a [proposal](p27.zst) but failed during the first completion attempt. No timeouts are counted as draws. The `trials*.tsv` columns are rank, one-based row, exit status, proof number, disproof number, expansions, slots used, reuse count, probes, known probes, pilot seconds and peak KiB. Status 2 means the pilot failed, 3 means completion failed. To try new inventories, set `WDL` and run `bash "$d/batch.sh" "$t/pilot" "$t/batch-$rank" "$rank"` per worker. All verdicts still require both independent replays.
