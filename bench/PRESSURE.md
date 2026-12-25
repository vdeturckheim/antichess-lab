# How much work does a sacrifice save?

The objective is elapsed time until a separate square-array move generator
has checked a finite antichess strategy and the solver has serialized it
in memory. This includes verifying **every** legal defense, mandatory
captures, en passant, king promotions, non-royal kings and stalemate.
Unknown includes budget exhaustion and rejected draw risks. A solved label
alone earns no credit.

## The 1.Nc3 certificate

Starting at [row one](../tests/harder.fen), the winning strategy for Black
begins 1...d5 2.Nxd5 Qxd5. White's first capture is compulsory.
The [gzip certificate](results/pressure/Nc3.json.gz) contains 119,483
tree nodes including the root, with a longest path of 66 plies from the
supplied position. Repeated subtrees are counted each time they appear.
A tree count cannot be compared directly to unique indexed positions.
This independently reproduces a known result for the opening.

```sh
gzip -dc bench/results/pressure/Nc3.json.gz > build/Nc3.json
build/replay "$(head -1 tests/harder.fen)" build/Nc3.json
# win,119483
head -1 tests/harder.fen | build/antichess pressure prove 1000000000 1 > build/new.json
```

Two independent invocations on the same host produced identical JSON
(SHA-256 `859eb5ccb0bd382f2fbdc44f29db185a3e4673c407051aa804c22840aaf5454c`).
The separate replay executable also accepted the strategy on macOS.
Changing just the first move to d7d6 failed replay.

| One billion slots, cold processes | Expansions | Elapsed seconds | Verified result |
|---|---:|---:|---|
| Weighted CPU 1 | 81,819,262 | 13.18 and 11.34 | Black wins |
| Standard DFPN 1 | 87,692,413 | 15.60 | Unknown |
| CPU race 8 | 103,313,450 | 3.08 | Unknown |
| CUDA bands 4096 | 103,385,647 | 9.91 | Unknown |
| CUDA negamax 4096 | 85,846,110 | 16.19 | Unknown |
| CUDA material 4096 | 97,743,984 | 47.27 | Unknown |

The successful worker needed 721,854,329 stored nodes and recorded
3,545,520 solved-table hits. In the race it received only 125M slots.
Runs ending unknown measure time to exhaustion. They have no measured
time to proof. All seven [hard openings](../tests/harder.fen) remained
unknown in both the one- and eight-worker trials at 200M total slots.

The six remaining roots (1.Nf3, 1.f4, 1.h4, 1.b4, 1.h3 and 1.c3)
also remained unknown with one weighted CPU worker and one billion slots
each. We ran three roots concurrently for this coverage check. Its wall
times are excluded from the latency comparison.

## Choosing a branch

A player with fewer pieces may be closer to shedding the rest. At an
unexpanded child, estimate the cost of proving a win for a side holding
`p` pieces by `2^min(10, floor(6p/16))`. Use the parent's counts for all
siblings. Charge the child its side's cost for proof and the other side's
cost for disproof. From the parent's perspective, a cheap child disproof is
attractive. Expansion replaces the estimates. Positive estimates cannot
certify a win or a loss.

* [CPU](../src/pressure.hpp) runs DFPN from the root with a private
  65,536-entry solved-position table per worker. It constructs nodes as
  needed and updates the parent sum using the changed child's contribution.
  A worker that reaches a depth limit can leave an unresolved branch.
* [The CPU race](../src/proof.hpp) divides the total slots among up to ten
  independent searches. Each gets a different estimate or DFPN threshold.
  Some plans use average material or give the second-best threshold extra
  slack. The first successful verifier stops the others. A build without
  OpenMP runs one search. Each worker adds a separate table outside the cap.
* [CUDA](../src/gpu.cu) keeps selection, expansion and propagation on the
  device. After the initial root expansion, material weights the children
  reached at the end of each forced sequence. The bands variant groups
  costs in the same power-of-two interval when selecting tied alternatives.
  Stored proof numbers retain their original precision.

## One position at a time

ASUS GX10, NVIDIA GB10, [machine details](results/machine.txt). Each
configuration warmed up on 1.e4. We pinned the process to cores 5–9 and
15–19. The first six [ladder positions](../tests/ladder.fen) were used
during development. Each received 20M slots and five timed repetitions.
Times below are medians in milliseconds, summed in the final row.

| Position | DFPN 1 | Weighted 1 | Race 4 | Race 8 | CUDA negamax 4096 | CUDA material 4096 |
|---|---:|---:|---:|---:|---:|---:|
| 1.e4 | 1.995 | 1.921 | 1.330 | 1.447 | 13.562 | 22.894 |
| 1.d4 | 2.305 | 2.124 | 0.876 | 0.808 | 10.883 | 11.695 |
| 1.d3 | 1.496 | 0.818 | 0.909 | 0.885 | 22.868 | 28.538 |
| 1.Nc3 e6 | 7.150 | 1.904 | 2.254 | 2.268 | 29.452 | 58.882 |
| 1.h4 f5 | 9.606 | 5.002 | 4.771 | 4.443 | 87.532 | 79.548 |
| 1.b4 h5 | 39.585 | 13.517 | 6.040 | 6.158 | 106.714 | 113.180 |
| Sum | 62.137 | 25.285 | 16.180 | 16.009 | 271.011 | 314.737 |

Most of the saving comes from 1.b4 h5. A single weighted worker expanded
116,850 nodes there versus 293,542 for standard DFPN. The eight-worker
race can use more aggregate work while reducing elapsed time.

### A separate 80-position sample

Seed 78413, every fifth row starting at row two after sampling two more
legal plies from each two-ply opening. Each root ran three times. A stable
result requires all three proofs. The paired columns restrict each row to
the intersection with standard DFPN at 2M. The last column includes every
attempt, counting each position by its median time, including failures.

| Method | Total slots | Stable / 80 | Common | Faster on common | Paired median speedup | All ms |
|---|---:|---:|---:|---:|---:|---:|
| DFPN 1 | 2M | 34 | 34 | — | 1.00× | 1695 |
| Weighted 1 | 2M | 33 | 33 | 26 | 1.45× | 1551 |
| Race 4 | 2M | 32 | 32 | 20 | 1.30× | 517 |
| Race 8 | 2M | 32 | 32 | 22 | 1.46× | 309 |
| CUDA negamax 4096 | 2M | 27 | 27 | 1 | 0.17× | 2470 |
| CUDA material 4096 | 2M | 32 | 32 | 2 | 0.13× | 14521 |
| CUDA bands 4096 | 2M | 32 | 32 | 3 | 0.26× | 1411 |
| Race 4 | 8M | 35 | 33 | 23 | 1.28× | 1909 |
| Race 8 | 16M | 36 | 34 | 21 | 1.22× | 2079 |
| DFPN 1 | 16M | 37 | 34 | 34 | 1.04× | 12743 |

At 2M the eight-worker race and both weighted CUDA modes proved the same 32 positions.
Their summed times on those proofs were 39.1 ms for the race, 795.7 ms
for material and 202.3 ms for bands. The race
also terminated unknowns quickly because each worker could fill only 250k
slots. With 2M per worker, it regained positions 7 and 55 and added 15 and
23. At this allowance all attempts together took longer than DFPN at 2M.

Bands beat standard DFPN on positions 10, 21 and 61. Weighted single-worker
CPU search was faster than bands on all three. For example, on position
21 the medians were 21.99 ms for standard DFPN, 7.69 ms for bands and
2.43 ms for weighted CPU.

At an equal 16M aggregate allowance standard DFPN solved 37/80 in
12,743 ms including failures. It gained positions 11, 48 and 67 over its
2M run. It still missed 15 and 23, the two additional wins from the race.
Their union covers 39 positions at the cost of running both. The archive
contains the latter two certificates, with 15,690 and 7,617 nodes.

## Why fewer GPU expansions took longer

At width 4,096 the material kernel improved the estimate of which branches
were worth expanding. Exact ties became scarce. Each round sends lanes
down the cheapest tied paths and synchronizes the grid. Only one lane can
expand any selected leaf. On 1.e4 this changed the mean useful leaves per
round from 929 to 90 and raised the round count from 129 to 295.

The bands kernel lets costs between neighboring powers of two share a
round. It brought 1.e4 down to 79 rounds and 7.51 ms. That is consistent
with the cost of narrow rounds being important. Grouping also changes
search order and total expansions, so it cannot isolate barrier cost alone.

| Kernel at 4096 | Ladder expansions | Rounds | Leaves/round | Sum ms |
|---|---:|---:|---:|---:|
| Negamax | 2,846,635 | 2,398 | 832 | 268.44 |
| Material | 855,552 | 3,586 | 163 | 312.89 |
| Bands | 591,116 | 813 | 509 | 95.45 |

This follow-up pinned the host to core 7. It used three timed trials
after warmup for each width from 128, 512, 1024, 2048 and 4096.
The table uses the median-time trial per root. The largest width tested
won for all three. The CPU race still finished the same six faster.

## Batches of 400 four-ply inputs

The four samples contain 1,506 distinct FENs. At least one configuration
verified a result on 598 of them across both experiments. There were no contradictory outcomes.

| Method | Verified at 500k | ms | Verified at 2M | ms |
|---|---:|---:|---:|---:|
| Standard CPU | 119.50 | 251 | 139.50 | 959 |
| New CPU, unit costs | 119.50 | 199 | 139.50 | 769 |
| Weighted CPU | 136.00 | 189 | 151.25 | 735 |
| CUDA negamax | 92.25 | 208 | 128.25 | 782 |
| CUDA material | 124.00 | 603 | 144.25 | 2172 |
| Ranked standard CPU | 118.25 | 108 | 138.08 | 403 |
| Ranked CPU, unit costs | 117.83 | 83 | 138.67 | 319 |
| Ranked weighted CPU | 135.25 | 76 | 150.50 | 299 |
| Ranked standard CPU + CUDA negamax | 118.25 | 124 | 138.50 | 485 |
| Ranked standard CPU + CUDA material | 119.00 | 413 | 138.50 | 1615 |
| Ranked weighted CPU + CUDA material | 135.50 | 411 | 150.75 | 1501 |

Full weighted CPU gained 9, 17, 13 and 8 verified results over standard
CPU at 2M across the four samples (seeds 28879, 91871, 64342 and 99324).
It was faster on each sample.

The unit-cost control accounts for most of the CPU time saving at 2M.
Changing only the open costs then added 11.75 results per batch on average.
Full weighted search gained 12.25 results and missed 0.50 relative to
standard DFPN. This is a useful gain in coverage, with exceptions.

For throughput, weighted CPU screening delivered about 504 verified
results/s at 2M. Adding CUDA to process the expensive half yielded one
additional result per four batches at about five times the elapsed time.
For required positions, use the full search. Screening intentionally
abandons some opportunities. At 500k, full weighted CPU also beat the
original full CPU at the same budget on both elapsed time and coverage.

### Follow-up with bands

We repeated the 2M comparison with the same four samples after the
width sweep. Bands at 128 threads averaged 145.50 proofs in 1,644 ms.
At 256 threads it averaged 144.75 in 1,215 ms. Weighted CPU averaged
151.25 in 735 ms. Pairing ranked weighted CPU with bands at 128 threads
gave 151.00 in 991 ms versus 150.50 in 301 ms for screening alone.
Across both budgets and all methods, the follow-up added four distinct
verified FENs to the first experiment's 594. CUDA found some different
proofs, but the tested split provided little benefit per second.

## Experimental protocol

The single-position CLI measures search and verification inside one process
per configuration. Startup, reading FENs and writing JSON to disk are
excluded. Each independent root gets an empty search tree and a new table
generation. A verifier rejects nonterminal repetitions and potential
clock claims conservatively. The finite resources and conservative checks
can leave a provable position unresolved. Results describe these engines,
positions and budgets on this machine.

The batch harness uses 20 CPU workers and 128 threads per GPU root
unless indicated otherwise.
Each of four seeds starts from all 400 two-ply openings and samples one
legal move at each of the next two plies. Some positions recur. Each mode
gets one warmup and three measured trials in rotating order. We report
the mean of per-batch median times and mean verified counts. The reporter
checks contradictory outcomes by full FEN across all four samples.
See [batch timing details](CAMPAIGN.md) for the shared harness.

* `cpu` uses the original DFPN. `unit` uses the new private search with all
  open costs set to one. `pressure` changes those costs to material weights.
* The ranked modes spend 1/32 of each root's allowance estimating its
  difficulty, then restart the easier half of unresolved roots using the
  remaining allowance. Lower minimum proof or disproof ranks first.
  `Skip` leaves the other half unknown. Hybrid runs give that half to CUDA
  while the CPU works. Ties are shuffled per trial. The standalone
  [ranked executable](../src/ranked.cpp) matches trial one.
* Slots include unexpanded siblings. Auxiliary memory, CPU core count
  and total effort differ. Throughput on a set that allows skips and
  latency for a specific required proof answer different questions.

## Reproduce

Use the [GB10 build](../README.md#build-and-reproduce) with OpenMP.
The scripts use the GX10 CPU numbering and CUDA installation path.
Allow at least 65 GB of free RAM for the largest tests. Run them serially.

```sh
bash bench/pressure-tune.sh
bash bench/pressure.sh
bash bench/pressure-hard.sh
bash bench/pressure-batch.sh
bash bench/pressure-width.sh
bash bench/pressure-nc3.sh
bash bench/pressure-bands.sh
bash bench/pressure-discovery.sh
bash bench/pressure-summary.sh
```

The [raw archive](results/pressure/raw.tar.gz) includes recorded FENs,
trial data, stress logs and two JSON strategies. To regenerate the
[single](results/pressure/single.csv), [batch](results/pressure/batch.csv)
and [width](results/pressure/width.csv) summaries without a GPU, build
the CPU tools, install Rust and run the following in a clean build tree.

```sh
mkdir -p build/pressure-study
tar xzf bench/results/pressure/raw.tar.gz -C build/pressure-study
bash bench/pressure-summary.sh
```

The tuning file uses position indices 1–6 in ladder order. Scale zero
selects the original DFPN. Policies 0–2 penalize moves outside the
sacrifice mask on both sides, the root side or the opponent's side.
Policies 3–6 use own, average, swapped or root-only material counts.
Slack 2 adds half the second-best cost to the switching threshold.
For example, policy 3 at scale 8 and zero slack reduced 1.b4 h5 from
293,542 expansions to 39,807 but increased 1.d4 from 11,889 to 26,865.
Use expansion counts for this exploratory sweep. Timings include cold
allocations and have only one observation per configuration.
