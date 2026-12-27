# Sharing proof subtrees across four 1.c4 workers

We tested whether one worker had already found a strategy needed by another. A second local pass found 500 direct matches. Giving every worker access to all four sets of matches raised the count to 1,073. The resulting graphs had **591 additional resolved paths** versus the second local pass, including 18 joined proofs. The archived joins cover 18 distinct full FENs, with 17 wins for White and one for Black.

These are local results, with no claim of novelty or a proof of the opening. The experiment measures recovery from existing certificates. It does not establish a sustained search speedup.

## Frozen comparison

The starting point was the [first local harvest](../harvest/README.md), including its recovered journal rows. We selected active unresolved FENs from each worker's graph and used the registered path for each one. We prefixed the path keys with a worker letter, allowing all four source journals to be scanned independently against the same 981,738 targets. The workers exchanged compressed target lists and matching proofs. Full journals stayed on the source machines. The [harvester](../harvest.cpp) replays every source and rechecks candidate trees at each target's own halfmove clock.

When multiple sources matched we kept the shortest JSON by byte count. We stripped the worker prefix and replayed the results in each destination graph. The control used only matches from that worker's own journal. Every other input was held fixed.

| Destination | Targets | Local matches | Pooled matches | Additional paths including joins | Additional joins |
|---|---:|---:|---:|---:|---:|
| A | 205443 | 356 | 709 | 363 | 10 |
| B | 301736 | 23 | 54 | 31 | 0 |
| C | 199597 | 95 | 282 | 195 | 8 |
| D | 274962 | 26 | 28 | 2 | 0 |

The source scans ran in parallel with ongoing research on GB10 machines. These elapsed times include indexing and replay. They exclude transfer, graph reconstruction and the subsequent experiment.

| Source | Journal rows | Replayed nodes | Seconds | Matches sent to A / B / C / D |
|---|---:|---:|---:|---|
| A | 344311 | 52204465 | 36.47 | 356 / 23 / 144 / 0 |
| B | 335420 | 38320806 | 20.83 | 89 / 23 / 51 / 2 |
| C | 411839 | 61163585 | 31.54 | 297 / 5 / 95 / 0 |
| D | 282459 | 23683068 | 13.37 | 0 / 4 / 0 / 26 |

## Changing one piece's location

The [second experiment](../relocate.cpp) tested the unchanged move tree from a source root on a board differing by one relocated piece of the same type and color. Side to move and en passant had to match. Hashes only select candidates. The code checks squares and replays the full JSON at the destination, rejecting illegal moves, missing forced replies, repetition and clock violations. We excluded direct matches from pooling.

| Worker | Candidate replays | Accepted | Additional joined proofs | Seconds |
|---|---:|---:|---:|---:|
| A | 857215 | 190 | 0 | 22.61 |
| B | 1126133 | 0 | 0 | 23.14 |
| C | 1333368 | 1 | 0 | 34.74 |
| D | 1044629 | 2 | 0 | 17.32 |

Only 193 of 4,361,345 attempts passed. None led to further joins in that frozen graph. We kept this as a research tool. The live workers received 718 still-open entries from both experiments combined and subsequently reported them resolved. Live activity overlapped the imports, so use the frozen comparison above for attribution.

## Replay and reproduction

From the repository root, verify both archives with the standalone CPU checker. Each compressed TSV row stores node count, worker-local key, FEN and JSON. The relocation test checks a harmless change, a new mandatory capture that invalidates a proof, and a clock violation.

```bash
p=bench/c4gpu/early
bash "$p/exchange/check.sh"
bash "$p/test-relocate.sh"
```

For an independent comparison on other snapshots use [compare.sh](compare.sh) with four frozen worker directories and a new output path. Each directory must contain all.tsv, seed, status.tsv, todo.tsv and trees/certificates.tsv from the same refresh. Use a machine with room for the journals and separate graph rebuilds. This script runs the scans sequentially on one host. The full research snapshots are not distributed.

```bash
bash "$p/exchange/compare.sh" "$A" "$B" "$C" "$D" "$OUT"
```

For relocation, append each worker's relocated.tsv to a private copy of its pooled journal and rerun lift with the same seed and all.tsv. Compare the new status.tsv against pooled-out/status.tsv. Never infer an opening result from these local trees without checking their full approach histories.
