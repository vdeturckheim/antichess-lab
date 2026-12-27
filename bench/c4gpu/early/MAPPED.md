# Memory-mapped certificate replay

Each refresh indexes a growing journal, then reads individual JSON proofs in frontier order. The original path used a sorted map and a stream seek for each archived proof. On Linux the optional LIFT_MAPPED build uses a hash index and reads from a private, read-only file mapping. It checks each record key. A torn final line is discarded as before. The view ends at the last complete original line, so later appends always use the checked stream path. Use one writer per directory and never truncate a file from another process during replay.

The [memo](MEMO.md) still checks every digest, and new proofs and joins go through the independent checker. Mapping changes the journal reader only. Search budgets, antichess rules and proof acceptance are unchanged.

## Frozen frontier measurements

Each GB10 ran the installed lift.base and a new mapped build on its own copy of seed, all.tsv and the packed journal. Production search continued concurrently. The first control run started from a copy of its private memo. The mapped build started cold, replaying every archived proof. These two runs are excluded from the paired timing. Warm runs used mapped, control, control, mapped order. GNU time measured elapsed seconds and peak RSS. See [all 24 measurements](mapped.csv), where fast denotes the mapped build.

| Worker | Paths | Direct proofs | Joined proofs | Warm control seconds | Warm mapped seconds |
|---|---:|---:|---:|---|---|
| A | 698,945 | 421,756 | 1,780 | 10.93 / 9.56 | 7.67 / 9.32 |
| B | 787,660 | 399,250 | 1,225 | 10.87 / 13.34 | 9.38 / 8.36 |
| C | 763,849 | 498,063 | 1,901 | 12.17 / 11.56 | 8.81 / 9.42 |
| D | 714,165 | 365,646 | 810 | 9.13 / 8.12 | 6.40 / 6.73 |

Warm refresh time fell from 85.68 to 66.09 summed worker-seconds, **22.9% less**. Output directories matched byte for byte after the initial comparison and after the warm runs, excluding the build-specific memo. Cold mapped runs took 17.89–38.94 seconds. Peak reported mapped RSS reached 5,749,504 KiB, including file-backed pages. The control peaked at 1,840,640 KiB. These are stage timings under varying load. GPU work overlaps replay, so a faster refresh can reduce time available for auxiliary searches.

## Reproduction

From the repository root on Linux ARM64 with GCC, OpenMP, GNU time and libcrypto.so.3, run

```bash
p=bench/c4gpu/early
bash "$p/test-memo.sh"
bash "$p/bench-mapped.sh" /path/to/frozen-worker /path/to/old/lift.base
```

Omit the second argument to compile both builds from the same revision. Supply a frozen worker directory containing seed, all.tsv and trees/certificates.tsv. Loose proofs are excluded. The historical multi-GB snapshots and private memos are omitted. The integration test covers interrupted appends, duplicate keys, immediate reads, restart, cache reuse and rejection of an invalid replacement.

## Live check

Across four machines the last pre-switch refreshes took 44.139 summed seconds including the auxiliary tail. The first warm refreshes after rebuilding the memo took 39.499 seconds, 10.5% less. See [live timings](mapped-live.csv), where round 0 is the cold rebuild. This is a single observational comparison with changing frontiers. Worker D increased auxiliary capacity from 384 to 576 and took longer overall. Its controller returned to 384 on the next refresh. All four workers resumed proof search.
