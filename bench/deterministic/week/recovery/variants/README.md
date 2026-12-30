# Keeping GPU alternatives in the next CPU search

**The four workers recovered 853 immediate parent wins from older GPU searches.** At the time of the local lookup, 672 exact histories had no usable parent witness in the corresponding destination library. They represent 654 distinct boards when the move clocks are omitted. They were checked and added to the running databases. All seven open White second moves after 1.c4 Nc6 remain open.

## Where a result was lost

The CPU selects a partial strategy. It also writes up to 48 legal moves absent from this strategy to a file called `variants`. The [supervisor](../../alternatives/renew.sh) sends a mixture of outstanding positions and alternatives to the resident GPU. It independently checks every returned certificate and indexes it. The old zero-step repair loaded only the original graph. It had no reason to ask the index for the newly solved alternatives.

The new [repair](../../repair.cpp) reads the adjacent `variants` when it reloads a checkpoint named `graph`. It verifies the parent link and target turn, looks for a witness, and replays it under the new history. An unknown alternative stays outside the graph. A loss for the child proves that the parent has a winning move. A win for the child can eliminate the proposed move. To prove a loss at the parent, all legal moves must lead to verified wins. The merger also preserves the largest retry count for a repeated key. Appending a zero used to erase that count.

## Checking the effect

We selected a completed round with many winning alternatives per worker. We froze each graph, variant list and GPU proof packet. Starting with a fresh database containing only that packet, we compared the same graph with and without its variant list. Both passes used zero search steps. The array and bitboard verifiers checked the returned certificates and every exported composition. The result isolates access to the missing moves. It omits the rest of the live database.

| Worker | Additional verified edges in graph | Open histories before | Open histories after | Previously absent parent witnesses installed across all rounds |
|---|---:|---:|---:|---:|
| A | 41 | 775 | 775 | 172 |
| B | 41 | 3,993 | 3,993 | 144 |
| C | 44 | 2 | 2 | 181 |
| D | 47 | 310 | 310 | 175 |

The [paired measurements](comparison.tsv) show that extra edges need not reduce the current frontier. These fixtures cover branches active under the original live book. With only the GPU packet, different branches can become critical. No speedup or progress at the opening follows from these counts.

After deployment we inspected 63 live rounds where the CPU checkpoint was newer than the installation and the GPU returned a checked alternative. The observation ended at Unix second 1798610781, exclusive. All 1,363 matching results were present in the subsequent graph, including 53 losing children that support a winning move at the preceding position. These are occurrences. The trials included ordinary GPU gap filling and concurrent database writes. They cannot isolate a time saving.

## Offline replay

From a Linux checkout with the [week build](../../), Bash, awk and zstd, use a new working directory.

```bash
week=bench/deterministic/week
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/variants/replay.sh" "$t/bin" "$t/out"
```

The script regenerates all 853 parent certificates and checks both full-history replays. It checks that every reported installation has a witness and independently recomputes the two counts of installed positions. [Unit checks](test.sh) cover a missing book entry, a known winning alternative, a corrupted parent link and a duplicate retry counter. The historical database contents and the act of installation cannot be reconstructed offline.

## Recovering older work

[Salvage](salvage.sh) takes an existing binary directory, a new scratch directory, then one or more shared search directories with `checked.db` or single search directories with `cache.db`. It finds reported losses for children that were proposed as alternatives and requires current full witnesses. It checks both implementations before and after composition. With `INSTALL=1` it adds missing parent witnesses, then reads them back and checks them again. The default skips installation.

In each [rank directory](data/), `hits.zst` contains the checked child proofs. The `install.tsv` columns are rank, local database number, full history, sign and installed tree nodes. The `final.tsv` columns are local database number, observations, distinct children, distinct parents, recovered children, parents already found, composed parents and absent parents. On B and D an empty input to a checker stopped an initial pass. The tool now handles empty sets. Those workers' `initial.tsv` rows cover completed installations before the restart. Their final passes already counted those as present. The installation list covers both passes. Database lookups run against concurrent writers.

The `live.tsv` fields are worker, observation, completion second, root, sought color, matching alternatives, losing children, CPU gaps, gaps after scouting and root sign. The paired table records worker, phase, CPU steps, root sign, gaps, vertices and book hits. A zero root sign always means unknown.
