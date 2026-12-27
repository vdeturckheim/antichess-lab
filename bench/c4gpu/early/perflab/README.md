# Ranking 1.c4 candidates on one GB10 CPU core

The [optional selector](rank-fast.cpp) cut combined rank time from 29.02 to 9.18 seconds over 24 ordered list comparisons on one frozen snapshot. The lists were byte-identical in all 24 comparisons. This saves about 1.65 seconds per pair of scout and deep selections on that input. The measurement excludes proof generation, replay and all GPU work. Time to an independently verified proof remains the campaign metric.

| Phase | Rows read | Rows selected | Pairs | Stock wall (s) | Optional wall (s) | Ratio | Stock peak KiB | Optional peak KiB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Scout | 4,916,560 | 2,400 | 12 | 22.33 | 6.43 | 3.47× | 1,116,160 | 845,376 |
| Deep | 351,338 | 330 | 12 | 6.69 | 2.75 | 2.43× | 381,440 | 200,960 |

[Per-run results](paired.csv) show elapsed and user-plus-system CPU seconds from GNU time with 10 ms resolution. Each row is a comparison. The order column names the binary run first. We used GCC 13.3 on Linux, CPU affinity to one large core, nice 15, with other search jobs running. Files were warm in the page cache. We tested turns 316–321 on the same estimates (856,200 rows), random sequence (10 million values), retry history through turn 315, and spare log (56,448 rows). All turns used width 17. The scout stage receives no history. Deep selection uses the parent policy. The same inputs are reused across turns, so rows are repeated measurements, not independent samples from the entire campaign. The two binaries were the worker's existing rank.policy and a fresh build of rank-fast.cpp. Compilation was excluded.

## Why this helps

* Read immutable regular files through private mappings. A 40-bit source offset and a 24-bit hash tag occupy eight bytes per FEN slot. A possible match must have equal full bytes and a newline at the same offset. This retains the quiet clock, move number, en passant field and first encountered path.
* Keep estimates in an open-addressed table with a bit filter. The filter can only skip misses. On ARM the hash uses two hardware CRC streams. Other platforms use the standard library hash. A hash alone never establishes equality.
* Prefetch up to 16 independent probes while consuming rows in their input order. The random sequence advances only for the first occurrence of each FEN. This preserves the numerical and ordering behavior of the [reference](../rank.cpp).
* Keep the original per-prefix choice rules. For the history-based replacement pool, build a heap on demand and pop just the required replacements. The original selector sorted every replacement for a touched stem.

The program requires 64-bit Linux, single-space FEN formatting and line-delimited input. A source larger than the 40-bit offset range is rejected. Never truncate files while selection is running. A worker should keep the original pipeline available as fallback. The code here does not modify the production driver.

## Reproduction

Run the small tests from the repository root.

```sh
p=bench/c4gpu/early/perflab
bash "$p/test.sh"
```

The 147 ordered comparisons include intentionally repeated FENs, growth of hash tables, short and long prefix widths, four retry histories, all three policies, very small random values, empty inputs and limits above the number of candidates. Four further cases check rejection of short or malformed inputs. These tests passed both the release build and a separate build with GCC AddressSanitizer and UndefinedBehaviorSanitizer.

With a private frozen snapshot containing estimates, children.tsv, todo.tsv, rank.jitter, waves/<turn>/focus/*.score and spare-runs/tried, compare the two implementations in both orders. The full live files are transient. Their [hashes](inputs.sha256) describe the measurement inputs. Supply a new snapshot to measure current conditions. The default reference is compiled from ../rank.cpp. Set REF_BINARY to a known compiled reference for a comparison with a deployed binary.

```sh
nice -n 15 taskset -c "$core" bash "$p/compare.sh" "$frozen" 316 6 > paired.csv
```

For a low-duty regression check, use a separate private directory outside the worker tree. Pass an absolute Unix deadline. The example allows up to one hour. The monitor copies only relevant rows and history files into a new temporary folder for each comparison and skips a sample if the source metadata changes during capture. It never executes the worker's binary. A differing list stops the monitor with failed status. A wall or CPU regression records slow status for further inspection. Each sample compares the two implementations in both orders for one turn. The default interval is 20 minutes. The monitor exits on stale worker progress or a stop file in its output directory.

```sh
until_epoch=$(( $(date +%s) + 3600 ))
nice -n 15 taskset -c "$core" timeout 3600s bash "$p/monitor.sh" "$worker" "$out" "$until_epoch"
```

## Four-worker deployment

On December 26 we compared a fresh build against the installed reference commands on each of four GB10 workers. We used 2,400 scout picks, 330 deep picks with the parent retry policy, width 17 and 576 spare picks. All 16 ordered lists matched, including the filter selecting open paths for import. One snapshot on D captured empty source files during an update and was discarded and recaptured.

[One reference-first pass per worker](rollout.csv) took 14.86 vs 5.74 summed worker-seconds for ranking, 4.53 vs 1.45 for spare selection, and 3.00 vs 0.14 for open-path filtering. Reference-first order may favor the second command via the file cache. The filter timings are particularly short. Use the paired tests above and [here](../perfspare/README.md) for more stable comparisons. Selection overlaps CPU replay. These timing ratios do not measure time to a verified opening proof.

On each Linux GB10, compile from the repository root and place the resulting binaries alongside the existing rank.policy and spare in a private, single-writer directory. Use [retry-rank.sh](../retry-rank.sh) as rank.native and [overlap.sh](../overlap.sh) as lift. Keep lift.base as the checker.

```sh
p=bench/c4gpu/early
g++ -O3 -std=c++20 -ffp-contract=off -mcpu=native "$p/perflab/rank-fast.cpp" -o rank.fast
g++ -O3 -std=c++20 -ffp-contract=off -mcpu=native "$p/perfspare/spare-fast.cpp" -o spare.fast
```

Both wrappers retain their reference implementations. Creating fast.stop in the worker directory disables the optional paths. The wrappers also retry the reference command if a new executable fails. All certificate checks remain unchanged.
