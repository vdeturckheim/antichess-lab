# Can the 3.a3 search also solve its siblings?

After **1.c4 b5 2.cxb5 d6**, Black still needs wins against nine third moves for this defense to work. We repeated the [empty-library discovery](../) on all nine and on 3.a3. Each position started from the full game history with its own blank database. Each had one CPU thread, at most 26 repair steps and a soft 520-second deadline between steps.

**3.a3 reproduced in 80.43 seconds including both checks.** The trace and strategy digest matched the earlier run on another GB10. All nine other searches reached the step limit. Together they spent 13,320,963,208 expansions and 2,053.21 summed seconds without a verdict. The longest worker's three timed jobs totalled 620.52 seconds. The four machines ran concurrently with other research.

| White move | Worker | Expansions | End-to-end seconds | Unresolved positions in this plan |
|---|---|---:|---:|---:|
| a3 | [0](rank0/results.tsv) | 379,300,193 | 80.43 | 0 |
| a4 | [1](rank1/results.tsv) | 1,571,066,169 | 174.56 | 14,570 |
| Na3 | [2](rank2/results.tsv) | 1,639,508,144 | 249.48 | 1,398 |
| b3 | [3](rank3/results.tsv) | 1,621,534,327 | 229.41 | 1,307 |
| b4 | 0 | 1,580,985,873 | 254.86 | 4,107 |
| b6 | 1 | 1,276,257,305 | 210.38 | 628 |
| Qa4 | 2 | 1,489,234,600 | 236.93 | 82 |
| Qc2 | 3 | 1,418,545,035 | 259.30 | 12 |
| f4 | 0 | 1,320,078,806 | 202.71 | 1,682 |
| g4 | 1 | 1,403,752,949 | 235.58 | 1,046 |

The last column describes just the selected partial strategy. A single unresolved position can contain a much larger problem. For example, the new 3.Qc2 attempt reached 3...Bb7 with 12 unresolved positions, while a different strategy for 3.a4 [already existed with eight](../../../a4/). The number can grow when the engine changes strategy or expands a position. We cannot infer the winner, a percentage solved or the remaining compute time from these counts.

## Reproduce from a fresh build

From the repository root on each Linux machine with GNU time, assign `rank` a different value from 0 through 3. Each run creates its own files.

```bash
p=bench/deterministic/week
d=$p/final/a3
t=$(mktemp -d)
CERT_NODES=2000000 bash "$p/build.sh" "$t/tools"
nice -n15 bash "$d/fresh.sh" "$t/tools" "$rank" "$t/direct"
bash "$d/siblings/collect.sh" "$t/tools" "$rank" "$t/direct" "$t/evidence"
cmp "$d/siblings/rank$rank/traces.tsv" "$t/evidence/traces.tsv"
```

The 19 columns of `results.tsv` are worker, history, search color, steps, sign relative to the mover, proof nodes, unresolved positions, graph size, book hits, inserts, expansions, then two sets of elapsed seconds, user seconds, peak KiB and exit code. The first set covers discovery. The second includes both independent rule checks when a proof exists. Sign zero is unknown. The per-attempt [trace format](../) has the starting history prepended. [SHA-256](rank0/sha256.tsv) covers the entire accepted row including the history and newline.

## Further search

We assigned the last task on each worker to a hybrid follow-up, covering 3.f4, 3.g4, 3.Qa4 and 3.Qc2. This preserves the original database and continues in a separate copy. Each round sends at most 96 eligible histories to the [resident GPU service](../../../gpu/), imports checked certificates, and resumes CPU repair. A missed history stays open. The script uses up to four rounds of 14 CPU steps, with a 780-second soft cutoff.

```bash
key=$(tail -1 "$t/direct/tasks")
RESIDENT_SLOTS=480000000 nice -n16 bash "$d/siblings/extend.sh" \
    "$t/tools" "$OWNER" "$t/direct/$key" "$t/extra"
```
