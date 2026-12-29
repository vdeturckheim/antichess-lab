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

This measures elapsed time for the whole verified batch. It gives no estimate of the cost of resolving the other 27 paths. We kept these caps for the second branch.

## A second branch

We followed **14.b3 Nxc1 15.a4 Nxb3 16.Na3 Nxd2 17.Nf3 Nxf3 18.Re1 Nxe1 19.Nc2 Nxc2 20.a5** in the [e-pawn line](../tactics/). From [eight continuations](transfer.roots) we selected all two-ply paths ending in promotion. That gave 150 histories with White to move and five legal promotions each. The 750 histories lead to 650 distinct FENs. Move orders can transpose. This is a tactical sample from the same opening, selected before testing the two fixed settings.

We split the sorted groups round-robin over the four GB10 workers. Slices have 37 or 38 parents each. Times are medians per slice, including certificate collection and two checks. For [the promotion histories](transfer.csv), each worker ran four paired trials. The first arm followed CPU, GPU, GPU, CPU on A and C, with B and D reversed. For the [direct search](direct.csv), each worker ran two paired trials in alternating order. In that file the trial column gives execution order within the worker. All counts below refer to distinct histories across the four slices, with repetitions excluded.

| Unit of search | Engine | Checked histories | Checked parents | Median ms per slice |
|---|---|---:|---:|---:|
| After promotion | CPU 12 | 681 / 750 | 128 / 150 | 37.85 |
| After promotion | CUDA | 684 / 750 | 128 / 150 | 206.16 |
| Before promotion | CPU 12 | 128 / 150 | 128 / 150 | 17.76 |
| Before promotion | CUDA | 128 / 150 | 128 / 150 | 42.95 |

The CPU finished first in all 16 paired trials after promotion. Seven of those CUDA calls took over two seconds with the shared service under load. All timings include waiting for the socket. Treat these as live response times. The trials do not isolate kernel performance or control for background load between experiments.

The [CPU](transfer.cpu) and [GPU](transfer.gpu) lists share 680 results. The GPU alone proved four additional Black wins and the CPU alone proved one. Both found the same 552 White wins. White needs one winning promotion to refute a Black move. For a Black win all five promotions must lose for White. Neither method achieved that for any of the remaining 22 parents. A [45M-slot CUDA retry](retry.csv) on those parents found no additional certificate. The retry records service time only.

The [replay bundle](transfer.tsv.gz) contains one checked strategy per history in the union, choosing CPU first on overlap. Its 685 histories use 13,209 replay nodes. The offline check reconstructs the same [128 White wins](direct.signs) from the subset for each engine. In the direct experiment we searched the parent itself, so the engine could stop as soon as it found a winning move. The CPU median was about 2.1 times faster with that choice of task. This comparison does not include the extra cost of composing parents from child results. The archived direct timing file labels winners by color after converting the raw side-to-move signs.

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
bash "$p/verify-transfer.sh" "$b"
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
# Run on each worker with its own ID and fresh output directories.
ID=A bash "$p/transfer.sh" "${args[@]}" "$w/after"
ID=A DIRECT=1 bash "$p/transfer.sh" "${args[@]}" "$w/before"
```

[compare.sh](compare.sh) retains the initial process-per-attempt harness for reference. It requires a deterministic binary directory with the weighted executable installed as compact. The native driver supersedes that harness for the sweep and validation.
