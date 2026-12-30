# Which side should we try after 1.c4 Nc6?

**Search 2.b4 for White.** It was the leading White move in all 12 cold searches. At every setting the position ranked above all four comparable Black wins and above four of nine comparable White wins. This gives a reason to try a White strategy after **this defense**. It leaves the outcome of 1.c4 Nc6 open. For a Black strategy, **1...c6 and 1...g6** deserve tests against 2.Nc3 and 2.c5 respectively.

The [earlier control](../alternatives/control/) showed how counting easy Black wins can mislead. After 1.e3 Nc6, Black beat 21 of 30 White moves even though White can win. Here we search the parent in both directions. We use no saved strategies, engine suggestions, GPU or endgame tables.

## Results at 6.4 million slots per search

Higher scores mean that the current search estimates less work to prove White than to disprove White, relative to the other rows. Zero has no calibrated meaning. Compare only positions with similar choices.

| After 1.c4 | Legal White moves | Flat | Weighted | Leading White move at this budget |
|---|---:|---:|---:|---|
| c6 | 22 | 1.747 | 1.842 | Nc3 |
| g6 | 22 | 1.870 | 2.002 | c5 |
| c5 | 21 | 2.001 | 2.114 | b4 |
| a6 | 22 | 2.527 | 2.517 | Qb3 in three trials, a4 in one |
| g5 (tentative index entry) | 22 | 2.692 | 2.849 | f4 |
| e6 | 22 | 3.058 | 3.553 | c5 |
| **Nc6** | **22** | **3.323** | **3.786** | **b4** |
| b5 | 1 | −0.091 | −0.193 | cxb5 forced |
| b5 2.cxb5 d6 | 22 | 4.169 | 4.398 | g4 in three trials, b6 in one |
| b5 2.cxb5 e6 | 22 | 4.388 | 4.897 | b4 |

The forced ...b5 position behaves differently. For example, the known White win 1.e3 b5 scores −1.248 and −1.670. The last two lines in the table condition on specific Black moves and do not cover all Black choices. A positive score can also describe a Black win, as in 1.f3 d5. No numeric win probability follows.

## How close are the controls?

See [all 58 positions](matrix.tsv) and [the pairwise comparisons](comparison.tsv). We compared immediate White second moves with 19–22 legal options, omitting already resolved cells. This excludes the eight locally replayed Black opening strategies because each forces a single White capture. Their first wide decisions on the first recorded line, when present, are separate diagnostic rows.

The four Black controls are [1.h3 Nh6](https://antichess.onrender.com/#pgn=h3), [1.c3 e5](https://antichess.onrender.com/#pgn=c3), [1.a3 e6](https://antichess.onrender.com/#pgn=a3) and [1.f3 d5](https://antichess.onrender.com/#pgn=f3). Against the nine unresolved, labeled White controls, all 36 White–Black pairs were correctly ordered at the largest budget with both profiles. At the smallest budget the counts were 34 and 33. These pairs reuse just 13 positions.

All nine White controls share 1.c4 and have 22 choices. The Black controls have 19 or 21 choices. The search could be recognizing this opening or branching structure. A [sensitivity check](normalized.tsv) subtracts log2(legal moves / 22) from each score to compensate for the initial sum across siblings. The two largest-budget counts become 36 and 35. The rank of ...Nc6 is unchanged in every column. This adjustment cannot remove opening selection bias. A future verified Black win after ...Nc6 would be a direct counterexample to the directional reading, even if the move ordering still helps.

## Labels and measurement

* **reply, wide** come from the eight [archived Black strategies](../../library/). **c4** covers the four [archived White wins](../../../c4root/plus/). Both rule implementations replay all 12 originals, including the 1.b4 DAG.
* **e3** uses [Watkins' result](https://www.jsbeasley.co.uk/losinge3.htm) for all twenty replies. **public** and **index** refer to the [public opening explorer](https://antichess.onrender.com/) and its [1.c4 table](https://antichess.onrender.com/#pgn=c4). These are external labels, with no imported proofs. **tentative** marks question marks on the displayed win lengths for 1.Na3 and 1.c4 g5. We excluded those entries and all unknowns from control labels.
* Each matrix cell pairs two independent native DFPN runs, targeting White and Black on a White-to-play root. The score averages log2(DN / PN) across the two runs. PN and DN are the root proof and disproof numbers for White. The search may exclude cycles, horizon cutoffs and stranded bishops. A missing, saturated or excluded root estimate gives NA. W or B in a score cell requires a replayed proof. The leading move uses the [splitter's selection rule](../shortcut/split.cpp), which can disagree with a final proof.
* [Raw columns](raw.tsv) are history, slots, profile, scale, target (0 White, 1 Black), move count, PN, DN, excluded flag, retained proof flag, expansions, slots used, pending root children, exclusions, suggested UCI move and search seconds. Flat uses 0/0, weighted uses 16/4. Both use 21 cache bits, zero slack and a 90-ply cutoff. Each trial starts over. The 160k, 1.28M and 6.4M caps are independent probes.
* 696 trials produced 59 proof outputs covering [nine roots](checked.tsv). Both verifiers checked each output. The [archive](shortest.zst) keeps the shortest serialized strategy found per root. [Process measurements](times) give batch/thread, wall seconds, user seconds and peak KiB on one shared GB10. Batches cover the first 36 positions, then 14 more, six more and the final two. Two low-priority threads ran concurrently. These timings reflect other workloads.

## Reproduce

On Linux from the repository root, the first replay regenerates the controls, checks the archived certificates and recomputes both comparisons. The optional final line repeats all searches and both rule checks. It compares the deterministic fields and certificate bytes.

```bash
week=bench/deterministic/week
p=$week/calibration-comparison
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$p/replay.sh" "$t/bin" "$t/review"
nice -n 17 bash "$p/replay.sh" "$t/bin" "$t/rerun" search
```
