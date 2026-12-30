# Halving memory during strategy completion

On a 2,366,506-state White proof, the compact index reduced mean peak process memory by **56%**. The four runs produced identical moves. The mean wall times differed by less than one tenth of a second, well within the variation on this shared worker. There is no evidence of a time improvement here.

| Index | Measured wall seconds | Peak KiB per run |
|---|---:|---:|
| Standard library | 34.05, 43.19 | 1,019,392 and 1,018,560 |
| Compact | 36.98, 40.20 | 438,144 and 451,072 |

[Raw measurements](measures.tsv) come from one GB10 CPU thread. The tested line follows [2.b4 Nxb4 3.Qa4](../../../../../alternatives/bc6/) through 15...d6 after 8...Nh6. This is a separate strategy for that history. It took 8,008,574 guide queries to propose all 1,443,123 White choices. Every run used the same [input plan](plan.zst), [504 table file hashes](files.sha256) and step cap. The [repeat](repeat.tsv) on the same input also saved 56% of mean peak memory and matched every strategy byte. The process measurements include loading and teardown, excluding prior plan discovery and independent verification. The [verified result](verify.tsv) reports 176 plies from the saved history.

[StableTable](../stable.hpp) stores entries in fixed pages and links them with 32-bit indices. Growth rebuilds the bucket heads while existing references remain valid. This matters when the recursive reset search holds a reference to the current plan while inserting descendants. The full 128-bit key is compared on each lookup. The index rejects overflow instead of recycling a live entry. The large-board dictionary and both verifiers are unchanged. The two modes differ only in the three maps used during traversal and recovery.

## Reproduction

Use the [pilot build](../) with `PILOT_CACHE=1` on Linux and set `WDL` to the absolute table directories. The original pilot plan used four-piece exits, profile 16, scale 4 and 51.5 million slots. The experiment freezes the plan so discovery variance cannot affect completion. The replay compares the resulting strategy byte by byte, checks the digest and runs both verifiers. Capturing peak memory requires GNU time.

```bash
p=bench/deterministic/week/recovery/strike/ten-g3/pilot
t=$(mktemp -d)
PILOT_CACHE=1 bash "$p/build.sh" "$t/bin"
g++ -std=c++23 -O2 -g -fsanitize=address,undefined -fno-omit-frame-pointer "$p/test-stable.cpp" -o "$t/test"
"$t/test"
bash "$p/memory/run.sh" "$t/bin" "$t/run"
```

Use `finish-small` with the [same arguments and checkpoint flags](../RESUME.md) as `finish`. For the interrupted run tests use the 39-file example set and a directory containing links to `finish-small` as `finish` and to the original `white` verifier directory. The stress test forces all keys into one bucket, crosses several page and bucket boundaries with a live reference, and exercises clear and reuse.
