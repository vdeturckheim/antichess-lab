# Search methods log

This log records which decisions can be carried into a new antichess opening. The [opening results](c4-campaign.md) have a separate evidence trail.

## 2026-12-26 · Engine suggestions

[Paired move ordering](fairy.md) with a persistent Fairy-Stockfish process recovered the same 49 of 64 positions at each of three seeds as plain ordering. Hint time outweighed the reduction in arcs. Keep plain ordering as the control. For deeper searches, test a separate intervention by choosing candidate branches once and reusing their hints. Compare completed parent proofs under equal total time. The [12.Kd1 case study](kd8.md) records proof outcomes, without attributing them to the engine.

## How to extend the log

Before changing the default, name the bottleneck, freeze inputs and choose a baseline. Change one setting per comparison. Record the revision, command, work budget, hardware, concurrent jobs, seed and whether tables or earlier proofs were available. Keep the tuned branch separate from other openings. Report failures, replay rejections, common wins, wins unique to each method, and time through verification. Include memory and energy if measured. Explain which result would reverse the decision.

Only promote a strategy after replay against all legal defenses from its claimed root. A transposition or GPU screening result may prioritize searches. Recheck the clock, repetition history and effective en passant rights before accepting the combined strategy.

## 2026-12-25 · Reusing proofs

**Keep reuse optional.** On the selected [rook-offer positions](../proving-c4/rc1/), a pool of 100 verified strategies raised recovery from 1/16 to 10/16 with divisor 1. The [earlier 59-position comparison](c4.md) went the other way. A large pool can include little relevant material. For a different opening, compare cold and seeded runs on identical inputs and charge seed construction separately. Record how often the pool supplies a whole root, a useful descendant or no hit.

## 2026-12-25 · GPU screening

**Use local results to schedule deeper work.** [Two six-ply screens](../bench/c4gpu/front/) produced 16,087 and 27,055 distinct follow-up FENs. These counts describe the work queue. A future comparison should measure verified parent closures per hour with and without pruning. The [CUDA leaf solver](../bench/c4gpu/leaves/) already emits replayable Black strategies. Compare the union of CPU and GPU successes against each method alone and report duplicate work.

## 2026-12-25 · Sibling costs across openings

**Keep divisor 1 for shallow cold searches at 350,000 arcs.** The [paired experiment](../bench/transfer/) tested whether dividing the cost of siblings beyond the largest by three would help when subtrees overlap. Both runs used solver revision f47b72e, one low-priority GB10 CPU process, no imported proofs and no tables. Other CPU and GPU jobs were active. Every counted win passed independent replay. Memory and energy were not measured for this experiment.

| Seed | Both solved | Only divisor 1 | Only divisor 3 | Neither | Common wins, ms (1 / 3) | All attempts, ms (1 / 3) |
|---|---:|---:|---:|---:|---:|---:|
| 20261225 | 41 | 6 | 0 | 93 | 590 / 1,120 | 14,911 / 13,590 |
| 20261226 | 39 | 6 | 0 | 95 | 516 / 907 | 14,540 / 13,423 |

Excluding 1.c4 and counting each distinct three-ply path once leaves **229 paths across six other openings**. Divisor 1 proved 80 Black wins and divisor 3 proved 70. The first setting recovered every win from the second. Divisor 3 finished the whole suite sooner, including failures, while divisor 1 was faster on the common wins. No opening result follows from a sample of White's second moves.

The two seeds share 15 paths across the full seven-opening suite. The six comparison openings have been studied before and are separate from the 1.c4 tuning line. The next test raises the cap to 1.4 million arcs. Revisit the decision if the discounted search finds complementary proofs or produces more wins per unit of elapsed time on the other openings.

## 2026-12-25 · Learned WDL for move ordering

**Keep neural ordering experimental.** The [DFPN comparison](../bench/guidance/) used two work limits and 166 endgames with a known Black win. The neural network trained on smaller material. At 150,000 arcs, ordering after clock resets recovered one extra five-piece proof and lost two six-piece proofs. The same differences persisted at 1.5 million arcs. A second plain permutation also recovered the extra proof at the smaller limit. The model added inference time. Use independent replay for every candidate and keep the model out of leaf adjudication. Test a different objective, such as cost to find a certificate, before using prediction in the opening campaign.

## Does scheduling help when every reply matters?

The [complete-parent experiment](../bench/learn-parent/) required a verified Black response to every legal White move. Over 15 paired trials of 2.5 seconds per arm including setup, the learned order completed 41 distinct parents and offer-first completed 30. The median first completion took 461 ms with learning and 125 ms with offer-first. One material fold contributed 29 of the 34 extra completions counting repeats. Test a cached model on other openings before changing defaults.

[Adding neural features](../bench/cost-wdl/) to a separate individual-job scheduler increased distinct verified coverage by 30 positions over two seeds at equal work. Both runs took longer even before counting scoring. All three studies, including the [draw weighting test](../bench/neural-draw/), preserve the exact rules for accepting a proof.

## December 26, 2026 — live 1.c4 throughput

Do improvements in individual phases translate to more checked results per second during search? At revision 8a1efc3 we extracted [four windows](../bench/c4gpu/early/day.csv) from the running workers. For each Pacific time below, take the first scout job0000 starting at or after the indicated time and the corresponding start eight waves later. Use the last completed verified and joins counters before each boundary. Every window spans two rotations of the four deep modes and adds 19,200 registered paths per worker. Count elapsed wall time including scheduling, checks and any concurrent experiments.

| Pacific start | Direct results/s | Net joined results/s | Registered paths/s |
|---|---:|---:|---:|
| 12:30 | 71.05 | 0.088 | 123.32 |
| 16:30 | 45.11 | 0.064 | 78.75 |
| 18:00 | 104.23 | 0.522 | 179.03 |
| 18:34:30 | 126.52 | 0.476 | 212.47 |

Sum the four workers' rates for each period using

```sh
awk -F, 'NR>1 {d[$2]+=$8/$7; j[$2]+=$9/$7; p[$2]+=$10/$7}
END {for(i=1;i<=4;i++)print i,d[i],j[i],p[i]}' bench/c4gpu/early/day.csv
```

The last window yielded 1.78 times the midday direct rate. Against 18:00 the direct rate rose 21.4% while net joined results per second fell 8.7%. Direct results count checked path records including imported certificates. Joins measure net changes in assembled proofs, which may later become direct results. Neither series measures unique positions across workers or progress toward the opening as a percentage. Frontiers, replay costs and active optimizations changed throughout the day. These are observations of production throughput, with no controlled estimate of time to prove the opening.

## December 27 · Selecting work for a Black proof

After [1.c4 b5 2.cxb5 d6](../proving-c4/d6/), the experiment reverses the usual objective. Black can choose a plan and must survive every White continuation. The [controller](../bench/cluster/critical/campaign/) measures changes to positions already open before a wave. A new leaf alone earns no credit. The separate replay of 92 shallow certificates rules out specific replies for Black.

These are the [first ten complete feedback records on each worker](../bench/cluster/critical/campaign/initial.tsv). Each wave includes a scout and a deeper search. Times sum worker seconds. Counts include exact FEN deduplication within each wave only.

| Policy | Waves | Seconds | Previously open positions resolved | Of those, assembled parents | Seeds resolved |
|---|---:|---:|---:|---:|---:|
| Original | 11 | 148 | 186 | 2 | 0 |
| Attacker oriented | 15 | 227 | 65 | 38 | 0 |
| Stronger ancestor weighting | 14 | 192 | 50 | 34 | 0 |

The original selector had the most resolutions and the fewest parent assemblies. All three policies had zero changes at the seed or its immediate children. A parent may close using work from an earlier policy. The workers also start from different positions, alternate budgets and contend for shared services. A matched comparison needs frozen frontier inputs, history, index, per-position budgets and independent replay. These observations do not establish a causal speedup.

For subsequent openings retain UCI paths, legal histories, clocks and replayable strategies. Keep policy scores separate from verified outcomes. Change the attacking side and seed width, reset local history and test transfer on held-out positions. The [partial sibling experiment](../bench/cluster/critical/priority48/) provides a controlled example of a position the scheduler could overlook.

## December 27 · Search the last missing reply

The [mixed frontier comparison](../bench/cluster/critical/priority48/) yielded 631 versus 660 verified child results, but the same six parents. We kept the reserve at zero. The distributed queue recovered from an empty snapshot and added another five verified paths.

On the independent [d6 line](../proving-c4/d6/), 39 shallow parents with several legal moves each lacked precisely one answer. Targeting those answers produced five White wins two levels higher. Every strategy begins with 4.b6. The two larger-budget retry passes on the residual cases produced no gains. Trial order and survivor bias preclude a ranking of the four search kernels. For the next opening, index unresolved siblings by exact FEN and rank search jobs by the number of shallow strategies they could complete. Verify each affected history separately.

## December 27 · Count changes at the decision point

We tested removing the six-second d6 pause at wave boundaries on workers A and C. Compare adjacent 113-second windows on those workers, summing increments in verified records and joins from the two lift logs per worker. The d6 lane rose from 1,945 to 2,739 verified records. The other concurrent lane rose from 3,894 to 4,190. Total joins stayed at 24, and no third move changed value. Different frontiers and shared service contention make this a scheduling pilot. B and D retain their pauses. See [setup](../bench/cluster/critical/campaign/README.md) for the split.

The [4.b6 test](../proving-c4/d6/) repeats a successful move with fresh search under every legal response. A useful metric is the number of complete strategies gained per elapsed hour at a fixed depth. Track how many replies each strategy still lacks so a run with thousands of new records and zero completed strategies is visible.
