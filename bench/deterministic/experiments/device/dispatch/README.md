# Using a CUDA probe to choose the DFPN target

In antichess, a single winning move can resolve a parent, while proving a loss requires covering every legal move. We took immediate parents of positions scheduled by a 1.c4 b5 2.cxb5 d6 scout search. Each task includes the full history from the initial board. The experiment asks whether a short CUDA probe can identify which positions deserve CPU time and which color the CPU solver should try first.

## Protocol

Worker C is one Linux GB10. The resident service uses the local read-only endgame index, two host threads, private search trees, counter128 and a maximum of 480 inputs per request. The CPU uses six threads, [weighted DFPN](../../cpu/) profile 14 and 131,072 slots per target. One pass can sometimes discover a proof for either side. A search direction is advice only. The independent checker replays all returned trees and a second audit checks the same full paths. For parent positions that also appear higher up in this sample, the harness composes any further certificates and rechecks the results. A missing answer remains unknown.

The clock starts with prepared histories and a warm service. It includes queue waits, probes, routing, search, file handling, composition and checking. Each arm starts over on the same ordered positions. The GPU and CPU slot counts have different meanings. The test concerns these operating points. No raw expansion count determines a winner.

| Arm | Work scheduled |
|---|---|
| gpu | CUDA only, one million slots per root |
| cpu | CPU tries both target colors, stopping after the first result |
| plus | CPU tries the current mover only |
| hybrid | Probe 32,000 CUDA slots. On misses, try both CPU targets when the smaller proof or disproof number is at most 64 and the larger is at least twice the smaller |
| direct | Same probe, then try one CPU target for each miss. Prefer the mover if the proof number is at most the disproof number |
| retry | Use the hybrid filter, try the preferred target, then try the opposite target on remaining misses when the smaller number is at most 20 |

The [native CPU driver](../../planner/promotions/batch.cpp) accepts `--directed` to select one target with a `+` or `-` before the history. The default remains two passes. A minus selects the opposite color. Neither sign changes the certificate.

## First comparison

The [2,350 histories](sample/roots) come from scout waves 6008–6019, after removing invalid histories and duplicate parent keys. This development sample includes 485 parent keys also seen while selecting settings on later waves. Times below are elapsed seconds for each full batch. See the [forward run](sample/report.csv) and [reverse run](sample/reverse.csv).

| Arm | Verified parents | Forward s | Reverse s |
|---|---:|---:|---:|
| gpu | 14 | 3.526 | 3.540 |
| hybrid | 106 | 9.994 | 14.198 |
| direct | 102 | 6.502 | 6.700 |
| plus | 97 | 6.390 | 6.635 |
| cpu | 106 | 12.169 | 11.901 |

The two-pass GPU filter reached all 106 CPU results on 2,009 CPU jobs. The timing order reversed when other clients resumed using the GPU. The trials do not isolate the effect of contention. Directing a single CPU pass added five checked parents over always selecting the mover, with similar elapsed time. The GPU preference agreed with the eventual winner for all 106 CPU results, yet four still required a different search pass. The first result prompted the retry policy. No win can be inferred from a preference alone.

## Follow-up on older scout waves

We took the [3,993 valid parent histories](overlap/roots) from waves 5996–6007. A check found 423 histories also present in the first comparison. Four of the 23 CPU results were shared. We retained [the original timing](overlap/report.csv) and repeated the experiment on the [3,508 histories](confirm/roots) left after removing all parents appearing in any of the later waves used for this study. These 3,508 are a subset of the previous 3,993. They are disjoint from the 2,350 sample. No tuning changed between these two runs. Each was one timing pass on a shared machine.

| Arm | Parents out of 3,993 | Seconds | Parents out of 3,508 | Seconds |
|---|---:|---:|---:|---:|
| retry | 22 | 11.811 | 17 | 11.740 |
| direct | 20 | 11.207 | 15 | 11.051 |
| cpu | 23 | 21.383 | 18 | 21.561 |
| hybrid | 23 | 18.971 | 18 | 16.399 |

The probe agreed with all 18 checked CPU results in the disjoint subset. The two-pass filter kept 2,937 jobs and reached the same 18 signed results in 16.40 seconds versus 21.56 seconds for both CPU passes everywhere. The single-pass route missed three and the selective retry recovered two of them.

The short probe produced useful ordering information on this selected queue. Use it to schedule work and retain a deferred queue for misses. Treat the apparent agreement only as a property of positions for which the CPU found a certificate. These measurements neither estimate prediction accuracy on unknowns nor indicate how close the opening is to resolution.

## Reproduction

Use the binaries from the [experiment instructions](../../) and an empty work directory. The offline test needs no CUDA hardware. It checks the signed union against both checkers, verifies the listed results by arm, validates root membership and checks that sample and confirm have no shared path. Each cohort stores one proof per solved path, choosing the first available arm. Each arm originally passed its own full replay.

```bash
p=$PWD/bench/deterministic/experiments/device/dispatch
bash "$p/verify.sh" "$b"
```

For timing, set `OWNER` to the [resident service](../) socket directory on a GB10 with the private endgame index already loaded. The order lists below use the arm names in the CSVs. Use GNU coreutils, Bash and the native tools specified above. The host used `nice -n10` for the comparison script.

```bash
bash "$p/../../planner/promotions/batch-build.sh" "$w/native"
g++ -O3 -std=c++20 -I. bench/cluster/critical/campaign/audit.cpp -o "$w/audit"
args=("$b" "$w/native/batch" "$w/audit" "$OWNER")
ORDER="gpu hybrid direct plus cpu" nice -n10 bash "$p/compare.sh" "${args[@]}" "$p/sample/roots" "$w/forward"
ORDER="cpu plus direct hybrid gpu" nice -n10 bash "$p/compare.sh" "${args[@]}" "$p/sample/roots" "$w/reverse"
ORDER="retry direct cpu hybrid" nice -n10 bash "$p/compare.sh" "${args[@]}" "$p/overlap/roots" "$w/overlap"
ORDER="retry cpu hybrid direct" nice -n10 bash "$p/compare.sh" "${args[@]}" "$p/confirm/roots" "$w/confirm"
```

In each directory `probes.tsv` records the direct arm's path, proof number, disproof number, expansions and sign. `by-arm.tsv` gives arm, path and checked sign from the mover's perspective. Raw in the CSVs counts directly returned certificates. Parents includes compositions. CPU jobs includes opposite-target retries. When comparing arms always check which signed paths overlap.
