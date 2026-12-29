# Reusing a verified journal prefix

The resident graph worker used to rescan every journal row and regenerate the on-disk memo every turn. In the opt-in `HOT=1` build it keeps the offset map and path-specific replay result in RAM. It hashes the entire previously complete journal prefix in 4 MiB blocks with SHA-256, using up to four threads. Only when every block agrees does it scan just the suffix. A replacement row changes its offset and is checked again. A different file, shrink or changed prefix discards the in-memory entries. The existing memo can still validate content on cold reads. Loose JSON has priority, its provisional offset is rolled back before the next scan and its mapped record must pass replay before reuse.

This assumes a single writer, a fixed seed and append-only path registration with the resident worker's existing rollback checks. Never mutate a mapped file concurrently. A digest is a cache check. Every published strategy still needs independent replay with its opening history. The cold memo can lag the journal, so a process restart may require extra replay.

## Measured cost

On a [frozen snapshot](frozen.csv) with 2,472,996 paths, 892,249 direct results and 17,487 joins, the previous worker took 30.16 s for the second turn. Two warm prefix runs took 9.60 and 11.39 s. All output files except lift.memo agreed byte for byte. The baseline started with a copied memo (64.21 s first turn), while the new worker started with an empty output directory (117.34 s). This trial preceded the additional loose-offset rollback safeguard. Its synthetic tests are below.

[Eight live sessions](hot-live.csv) across four GB10 hosts provide a second check. Each sample uses the last four turns before replacement and turns 2–5 after replacement. The restart itself averaged **135.39 s** and is recorded separately as first. Wall time averaged **19.19 → 9.53 s** over 32 turns per group (2.01×). CPU seconds averaged 18.67 → 14.19. The full search also runs CUDA and ranks tasks between refreshes. Concurrent jobs, IO and graph sizes varied. These are graph refresh measurements only.

| Worker | Kd8 before / after (s) | d6 before / after (s) |
|---|---:|---:|
| A | 17.30 / 8.87 | 17.07 / 11.01 |
| B | 17.87 / 8.94 | 15.50 / 6.42 |
| C | 27.35 / 10.75 | 13.50 / 8.99 |
| D | 22.99 / 9.47 | 21.92 / 11.79 |

## Reproduction

On Linux with GNU C++, OpenMP, libcrypto.so.3 and patch, run from the repository root.

```bash
p=bench/c4gpu/early/perflift
w=$(mktemp -d)
HOT=1 bash "$p/incremental.sh" "$w/hot"
bash "$p/hot-test.sh" "$w/hot"
HOT=1 OMP_THREAD_LIMIT=4 bash "$p/resident.sh"
HOT=1 OMP_THREAD_LIMIT=4 SANITIZE=1 bash "$p/resident.sh"
awk -F, 'NR>1{n[$3]++;s[$3]+=$6;c[$3]+=$7}
  END{for(i in n)print i,n[i],s[i]/n[i],c[i]/n[i]}' "$p/hot-live.csv"
```

The tests exercise append, rollback, partial lines, same-length edits, invalid replacements and loose files. For private frozen snapshots provide the earlier and later directories as the two arguments to resident.sh. In the single frozen timing trial both workers read the same seed, all.tsv and trees/certificates.tsv, and received the line trees twice or three times on stdin. Compare with `diff -qr --exclude=lift.memo` on their separate output directories. The [switch helper](switch-hot.sh) assumes the lab's active watch loop, locks and directory layout. It waits for a natural batch exit and preserves inc1.prehot. It is unnecessary for local tests.
