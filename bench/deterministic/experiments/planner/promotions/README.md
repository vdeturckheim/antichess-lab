# Time to the same checked answers on 105 promotions

**A large fixed slot cap made CUDA look 4.1 times faster. Tuning both caps to recover the same 78 answers changed the ranking.** In a new timing pass on those inputs, the 12-worker CPU median was 46.84 ms and the warm CUDA service median was 60.42 ms. This is an operating-point comparison for one narrow part of 1.c4. It does not predict time to an opening proof.

## Why these positions?

On the [7.exf3 branch](../tactics/), we explored a candidate line reaching a White pawn on d7. Black has 21 legal choices at move 24. After each, White has exactly five legal promotion choices. The [105 complete histories](keys) include 25.dxe8 promotions when that capture is mandatory. The legal non-royal king promotion is particularly important.

| Promotion | Black wins | White wins | Unknown |
|---|---:|---:|---:|
| Queen | 21 | 0 | 0 |
| Rook | 20 | 1 | 0 |
| Bishop | 13 | 0 | 8 |
| Knight | 20 | 1 | 0 |
| King | 0 | 2 | 19 |
| Total | 74 | 4 | 27 |

All paths have Black to move. In **12** of the 21 groups, the four conventional promotions all lose for White and the king promotion remains unknown. Omitting that choice could create a false Black proof. The [reference signs](signs.tsv) come from replaying full certificates, including all pre-promotion moves. Unknowns could go either way. There is no sampling claim about the average promotion.

## The tuning experiment

The [first comparison](paired.csv) used a process per CPU attempt and a resident GPU. To reduce launch overhead we added a [single-process native batch driver](batch.cpp) with private search state per task, dynamic scheduling and ordered output. Each worker uses the weighted DFPN solver with profile 14, scale 6, cutoff 96 and a fresh cache of 12–18 address bits depending on the cap. Each CPU target color can spend up to half the total cap. A checked first result avoids the second attempt. A GPU root gets the full cap. The search algorithms, work per slot and access to the resident endgame index differ. Slot limits describe configuration, not an equal amount of computation.

The [coarse sweep](sweep.csv) used two runs per arm on each of four GB10 hosts. Workers A and C ran CPU, GPU, GPU, CPU. B and D reversed that order. The CPU used six threads. CUDA policies were bands128, counter128, negamax128 and material128 respectively. The standard GPU socket was already warm. The worker group was also running a live search.

| Total cap per history | CPU mean checked | GPU mean checked | CPU mean ms | GPU mean ms |
|---:|---:|---:|---:|---:|
| 4,096 | 75 | 47 | 16.6 | 17.8 |
| 16,384 | 77 | 72.75 | 25.3 | 24.1 |
| 65,536 | 78 | 77 | 65.9 | 31.8 |
| 262,144 | 78 | 77.5 | 211.2 | 64.8 |
| 10,400,000 | 78 | 78 | 6,776.6 | 1,660.9 |

Fractions are averages across repetitions. At the largest cap both engines spent most of the extra time on the same 27 unknowns. A [finer sweep](finer.csv) recovered the same 78 paths on all CPUs at 49,152 total slots. The bands128 GPU recovered them at 262,144. Other settings can also match the reference. Tuning and validation share the same positions.

## Paired validation

We then ran bands128 and both CPU widths on each host for four rounds. CPU widths exchanged first and last place on successive rounds. All 48 [observations](validation.csv) matched the complete list of signed paths. Timings start with a prepared input and end after certificate collection, independent full-prefix replay and a second audit using the same square-board rules. Timings exclude compilation, preparing the FENs, resident GPU startup and the final reference comparison. The GPU uses two host threads. One GPU observation took 3.585 seconds under concurrent load. It is retained in the data.

| Engine | Total slots per root | Median ms | Mean ms |
|---|---:|---:|---:|
| CPU, six threads | 49,152 | 51.71 | 56.87 |
| CPU, twelve threads | 49,152 | 46.84 | 52.45 |
| CUDA, bands128 | 262,144 | 60.42 | 280.39 |

This measures elapsed time for the whole verified batch. It gives no estimate of the cost of resolving the other 27 paths. A practical next comparison would tune on this batch and test on a different family of forced promotions.

## Reproduce

Use the native binaries from the [experiment instructions](../../). The offline CPU test needs no GPU or tablebase. Search emits candidate strategies. Accept only what passes the independent checker.

```bash
set -euo pipefail
p=$PWD/bench/deterministic/experiments/planner/promotions
bash "$p/batch-build.sh" "$w/native"
"$b/check" --positions <"$p/keys" >"$w/positions"
unset ORDER_MOVE FRONTIER_TT
DISCOUNT=14 "$w/native/batch" 24576 6 <"$w/positions" >"$w/candidates"
"$b/check" <"$w/candidates" |cut -f1,2 |LC_ALL=C sort |cmp - "$p/signs.tsv"
bash "$p/../tactics/verify.sh" "$b"
```

On a Linux GB10 with the [full service](../../device/) and matching local endgame index already resident, set `OWNER` to its socket directory. The validation harness checks every new sign file. Replace the policy and execution order for workers B–D as described above.

```bash
g++ -O3 -std=c++20 -I. bench/cluster/critical/campaign/audit.cpp -o "$w/audit"
args=("$b" "$w/native/batch" "$OWNER" "$w/audit")
export ID=A ORDER="cpu gpu gpu cpu"
bash "$p/sweep.sh" "${args[@]}" bands128 "$w/coarse"
CAPS="32768 49152 65536 98304 131072 196608 262144 524288 1048576" \
    bash "$p/sweep.sh" "${args[@]}" bands128 "$w/fine"
ID=A bash "$p/validate.sh" "${args[@]}" "$w/validation"
```

[compare.sh](compare.sh) retains the initial process-per-attempt harness for reference. It requires a deterministic binary directory with the weighted executable installed as compact. The native driver supersedes that harness for the sweep and validation.
