# Do engine suggestions help prove an opening?

All runs used Linux GB10 hosts, native C++ search and an independent 64-square opening replay. The public results include ordered input lists, [raw attempts](results/), frozen suggestions, result sizes and output hashes. No external engine result was accepted as a proof.

**The tested single-move hint did not increase coverage.** Reusing a previously checked strategy did. The first result applies to this ordering policy and budget. It does not rule out better ways to use a variant engine.

## One profile per root

Each attempt used 18 cache bits, scale 6, zero slack and a 96-ply search cutoff. If needed the solver ran the other target color at the same cap. The guided runs asked [Fairy-Stockfish](guide/) for 10,000 nodes per position. The native runs used the existing bitboard order. A suggestion only rotates the first move at the root.

| Cohort | Ordering or source | Slots per attempt | Workers | Verified | Expanded | Elapsed s |
|---|---|---:|---:|---:|---:|---:|
| 20 openings | Native | 2M | 3 | 3 | 67,416,340 | 4.66 |
| 20 openings | Guided | 2M | 3 | 3 | 67,414,359 | 5.58 |
| 20 openings | Saved hints | 2M | 2 | 3 | 67,414,359 | 6.89 |
| 219 d6 positions | Native | 4M | 3 | 97 | 978,075,576 | 69.71 |
| 219 d6 positions | Guided | 4M | 3 | 97 | 978,080,105 | 74.77 |
| 219 d6 positions | 110 known roots and native search | 4M | 2 | 110 | 862,779,591 | 94.45 |
| Same book trial on another host | 110 known roots and native search | 4M | 2 | 110 | 862,779,591 | 97.00 |

Times are single whole-process wall measurements through independent verification. Host load varied under ongoing searches. The .time files give elapsed seconds, maximum RSS in KiB for a measured process (not the sum of concurrent workers), and SHA-256 of proofs.tsv. Compressed CSV files contain per-attempt data. Search counters exclude generating the hint, book matching and independent replay. Different host loads and worker counts preclude a controlled latency ranking. These are CPU experiments. [Separate CUDA probes](../cluster/critical/OPTIMIZATION.md) use different budgets.

* The [three direct proofs](results/first.tsv.gz) are Black wins after **1.d3, 1.d4 and 1.e4**, with 622, 193 and 255 expanded nodes. The concatenated certificate file was byte-identical across opening trials. The [library](library/) supplies seven checked full JSON roots without requiring their rediscovery. It verifies the 1.b4 DAG separately. No new opening outcome is claimed.
* The d6 set comprises 110 [known White wins](../../proving-c4/d6/) and [109 remaining replies](d6-open.txt) after 1.c4 b5 2.cxb5 d6 and ten third-move choices. Guided and native search found the same 97 keys, all already known. Three guided proofs were smaller, two larger and 92 had the same size. Total replay nodes rose from 186,802 to 188,006. Both book runs returned identical proof bytes. All 109 remaining replies stayed open.
* A separate [follow-up](results/cut/) matched 20 root tasks against 20 two-ply tasks selected using guided priorities at 1M slots. B used the planner (33,633,954 expansions in 3.79 s), D direct search (33,784,798 in 3.80 s). Both recovered the same three wins. Of the 13 known d6 positions missed at 4M slots, C recovered two directly at 6M in 14.63 s. A spent 54.18 s on 60 planned obligations at 6M and recovered one. Both recovered 3.Na3 Qd7. The composed proof was smaller at 9,297 versus 10,477 nodes. The task counts differ. Splitting every query is expensive.

## From stored proofs to outstanding defenses

We next applied the planner to the 109 remaining d6 roots. The [corpus study](reuse/) found 76 legal transfers from 846 source rows. Two matching White wins had no corresponding exact root key in the source. Three proposed White moves already covered one of two Black responses. Searching the other response exposed a concrete counterexample.

**After 3.Qa4 Bh3 4.Qxa7, Black wins with 4...Rxa7.** The checked 147-node loss for White becomes a 148-node winning Black strategy at 4.Qxa7. This rules out one White fourth move. White may still have another move after 3...Bh3. The two other proposals, 3.Na3 e6 4.b6 and 3.b4 e6 4.b6, still require a White win after 4...cxb6.

| Target set | Paths | White wins | Black wins | Unknown |
|---|---:|---:|---:|---:|
| One missing defense | 297 | 0 | 56 | 241 |
| Two or three missing defenses | 258 | 50 | 13 | 195 |
| White fifth moves tried after the two ...cxb6 lines | 44 | 0 | 17 | 27 |

All counts refer to the side that wins the game, irrespective of turn. The 56 losses for White in the first run yielded 56 Black parent witnesses across 22 third-reply roots. The second run yielded another 13 parents and isolated 27 new last defenses. **None of these counts is a fraction of 1.c4 solved.** The two first submissions including subtrees and composed parents found 15 and 10 open paths respectively in the running graphs. Each of those 25 registered paths subsequently had the expected sign. Parallel searches continued, so this cannot identify first discovery.

### Escalation

We searched the [29 remaining single defenses](results/last.txt) with three profiles, both target colors, 92M slots per attempt and three workers per host. All **174 attempts** completed with **15,661,406,386 expansions and zero new verified outcomes**. [Statuses and attempts](results/last/) are archived. The reporting command initially expected a nonempty verified.tsv even when the run found nothing. We checked the completion markers, status rows and empty proof outputs on all four hosts. The runner now creates an empty verified.tsv for a completed run with zero accepted proofs.

The next live batches carry checked subtrees into the next round while skipping previously attempted exact keys. This is a coverage experiment. The first two batches on each host covered 256 additional paths with no d6 reply root closed. Separately, after the [queue snapshot adjustment](../cluster/critical/priority48/SNAPSHOT.md), rounds 274 through 278 each submitted 384 local tasks on every host. These counts precede cross-host deduplication.

### Reproduce

Run from the repository root. These checks replay stored evidence and exercise both engines' move orders using frozen suggestions. The timing scripts require GNU time. All generated directories stay outside the repository.

```bash
d=bench/deterministic
w=$(mktemp -d)
bash "$d/test.sh"
bash "$d/build.sh" "$w/bin"
bash "$d/results/replay.sh" "$w/bin"
bash "$d/bench.sh" "$w/rerun"
bash "$d/reuse/d6.sh" "$w/archive"
BOOK="$w/archive/corpus.tsv" bash "$d/round.sh" "$w/bin" "$d/d6-open.txt" "$w/plan" 0
awk '$5==1{print $1}' "$w/plan/plan.tsv" | cmp - "$d/results/singleton.txt"
awk '$5==2||$5==3{print $1}' "$w/plan/plan.tsv" | cmp - "$d/results/pairs.txt"
```

For a fresh computation use solve.sh on [the first list](results/singleton.txt) with PASSES=2 and 9,000,000 slots, then [the second](results/pairs.txt) with PASSES=2 and 8,500,000. The first list assigns successive tasks cyclically to A–D. In the second, keep siblings together, assigning successive distinct 29-character parent paths cyclically. Assign the 29-target escalation cyclically as for the first cohort. The [29 targets](results/last.txt) concatenate each worker's sorted single missing defenses, then the first two ...cxb6 paths. The scripts in [the results directory](results/replay.sh) check the composition and list construction.

The [cut files](results/cut/) also include a 143M-slot White-target probe of the first three missing defenses. The records prefix compact output with worker and key. A–D respectively used (scale, slack, depth) of (5,4,144), (14,8,80), (6,0,128), (10,2,160) with 21 cache bits. All four refuted 4.Qxa7. The shorter A witness replaces C's 213-node witness only after both pass independent replay. The 44 fifth moves came from expanding the first two missing defenses, sorted by legal reply count then key, assigned cyclically and searched with PASSES=3 at 36M slots. Compressed CSVs without a suffix combine those 37-character paths with the first cohort's 33-character paths. No data in these experiments establishes historical novelty.
