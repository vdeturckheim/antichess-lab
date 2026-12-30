# Testing Black's moves after 19.g5

**White wins against 18 of the 26 Black moves in this archive.** Eight have no verdict here. This is one decision inside 1.c4 Nc6 2.Qc2. It provides no percentage estimate for the full opening.

| Evidence | Distinct moves covered |
|---|---:|
| [20.e4 after 19...Ng6](../e4/) | 1 |
| [First CPU worker](rank0/) | 6 |
| [Second CPU worker](rank1/) | 6 |
| [CUDA follow-up](gpu3/) on the 13 misses | 1 |
| [19...Rd3 and 19...Rd4](two-rooks/) | 2 |
| [19...h5 and 19...h6](h-pawn/) | 2 |

The remaining Black moves in UCI notation are `a7a5 a7a6 c8a8 d8d2 d8d6 d8d7 e7g8 g7g6`.

The [GPU screen](coverage/) tested all 173 White choices under the 12 moves that remained after the first tally. Four later completions produced the new total. In the [wing pawn study](wing/), 20...Rb8 is the last unclassified defense after 19...a5 20.Kxa5.

## What the workers did

The CPU survey split the legal replies in sorted order between two Linux GB10 workers after setting aside 19...Ng6. Each trial used profile 16, scale 4, 6.2 million search slots, three-piece exits and a ceiling of 1.2 million guide steps. The results files give move, process exit code, proof and disproof numbers, expansions, slots and the remaining pilot counters. Exit 2 means no usable plan. A zero only counts with the two external replays.

The 12 victories took 14,736 states across the separate streams. Eleven of them also fit the one-million-node JSON limit. The remaining one, 19...Rg8, would expand to 140,987,485 tree visits from just 10,422 stored states. We keep it as a checked move stream.

All four GPU workers then tried the same 13 histories at 48 million slots, with a different policy on each. Three proved **19...Rh8** loses. These are three witnesses for one outcome. The fourth configuration returned no result. Workers shared the GPUs with ongoing searches. The trial used different budgets and a selected sample, so it cannot rank CPU and GPU speed.

| Policy | Verified tree nodes for 19...Rh8 | Wall time for 13 histories |
|---|---:|---:|
| [counter128](gpu0/rounds.tsv) | 2,958 | 18.17 s |
| [bands128](gpu1/rounds.tsv) | 3,204 | 26.47 s |
| [material128](gpu2/rounds.tsv) | Unresolved | 14.75 s |
| [negamax128](gpu3/rounds.tsv) | 2,857 | 13.98 s |

## Check the count without a GPU or tables

Run from the repository root with Linux, Bash and Zstandard.

```sh
week=bench/deterministic/week
d=$week/recovery/strike/ten-g3/e5/ka5/g5-replies
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/updated.sh" "$t/bin" "$t/white" "$t/checked"
```

The [original tally](tally.sh) reproduces the first 14. The updated program replays the opening, generates every legal Black reply, replays every certificate with both verifiers, deduplicates by full history and writes the remaining keys. The smaller standalone [CPU replay](replay.sh) also exports `trees` for the checked JSON book.

## Repeat discovery

Build the [pilot](../../../pilot/) and supply local antichess tables in `WDL`. For each CPU rank 0 or 1, use a separate trial directory. The CUDA pass requires a [resident service](../../../../../../gpu/) in `owner`. Use a separate directory per policy rank from 0 to 3.

```sh
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/survey.sh" "$t/bin" "$t/pilot" "$t/trial" "$rank"
bash "$d/collect.sh" "$t/white" "$t/trial" "$t/archive"
bash "$d/cuda.sh" "$t/bin" "$t/white" "$owner" "$t/gpu" "$policy_rank"
```
