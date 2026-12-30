# What if every White move gets its own budget?

**Keep pursuing 2.b4 against 1...Nc6. Test 1...c6 as Black's first candidate for a refutation.** This experiment supports both priorities. It gives little basis for calling 1.c4 a win or a loss. The [direct certificates](../../../../../../c4root/) still cover four of Black's twenty first replies.

The [parent search](../) could spend most of its effort on one attractive continuation. To check that choice, we restarted separately after every legal White second move in the same twelve positions. We used the same two settings, targeted each side and allocated 1.6 million slots per search. We then repeated the three top scoring continuations per position at 12.8 million slots. One control had only one legal move.

| Black reply after 1.c4 | 1.6M leader | 12.8M leader | Its score at 12.8M | Next at 12.8M | Its score | Legal Black responses to leader |
|---|---|---|---:|---|---:|---:|
| Nc6 | b4 | b4 | 3.132 | c5 | 0.821 | 1 |
| c5 | b4 | b4 | 0.549 | Nc3 | −1.130 | 1 |
| g6 | c5 | a4 | −0.947 | c5 | −0.999 | 21 |
| c6 | Nc3 | Nc3 | −1.415 | a3 | −1.765 | 21 |

The averages in this table measure search difficulty. At these roots Black is to move, so we use log₂(PN / DN) to score from White's perspective. The [previous sign convention](../../../) applies to White-to-move positions. We average the log ratios across both target colors and both weighting profiles. A larger number favors investigating White's move. We exclude heuristic cells with an exhausted, pending or excluded root, and separate independently verified results. The two profiles share code. Repeating them checks sensitivity to settings.

## Why we cannot convert the rankings to odds

The best score after **1.f3 d5** was **+1.079** for 2.c4, even though our [control label](../../../#labels-and-measurement) says Black wins. After **1.e3 b5**, a known White win, White's only legal choice 2.Bxb5 scored **−1.143**. A threshold at zero would get both wrong. The scores are sensitive to compulsory moves and the number of replies. Against ...Nc6, 2.b4 gives Black one legal reply while 2.c5 allows 22. Against ...c6, all three candidates allow 21 replies and both profiles favor 2.Nc3. That comparison is less affected by move counts.

The shortlist was selected by the same engine at a smaller budget. Control labels include external results. We have no controls for a proven draw. This test cannot establish win probabilities or turn an unresolved branch into a result.

## Checked outcomes and cost

Four Linux GB10 hosts each ran two low-priority native CPU processes at a time. The first pass made 928 searches across 232 histories. The second made 136 across 34 histories. They expanded **967,599,702** and **1,739,878,137** nodes respectively. Combined user CPU time was **737.73 s**. The largest single-process peak was **433,664 KiB**. Timings exclude building the binary, generating inputs and the two external replays. No GPU, endgame table or shared search cache was used for these trials.

On a clean rerun of rank 1, all 236 first-pass records and 36 deeper records matched the first 15 columns of the original records, excluding elapsed time. The checker output also matched for all 23 retained strategies. The initial collection attempt had supplied duplicate history keys from different profiles to a checker. We split the inputs by profile and verified them independently before selecting one stream per key.

The small pass independently verified Black wins at **89 distinct White second moves** across controls and research positions. All 11 wins recovered here after 1...Nc6 are already in the [15-move inventory](../../../../alternatives/). Against 1...c6 the two verified White mistakes in this pass were **2.d4** and **2.e4**. The larger pass solved none of its shortlisted positions. No claims of novelty follow from the counts.

[Scores](scores.tsv) contain slot budget, history, Black legal move count, White move, flat score, weighted score and mean. B indicates a checked Black win. Each rank directory contains raw measurements in the [trace format](../../../trace.cpp), one compressed strategy per verified history, checker results and time records. Time rows give target, elapsed seconds, user CPU seconds and peak KiB. The collector checks every successful strategy separately by profile before retaining the shortest serialized tree per history.

## Reproduction

From a Linux checkout with the [week tools](../../../../) built under `w`, use the following offline validation. It generates the legal second moves, checks reply counts, replays the retained certificates with both rule implementations and reproduces the shortlist and scores. It requires Bash, C++23 for new builds, GNU tools and zstd.

```bash
p=bench/deterministic/week/calibration-comparison/deep/extension/responses
bash "$p/audit.sh" "$w" build/response-audit
```

For a fresh trial use a separate host for each rank from 0 through 3. Supply its number in `r`. Results are written under the new run's export directory.

```bash
nice -n15 bash "$p/trial.sh" "$w" "$r" "build/cold-$r"
nice -n15 bash "$p/extend.sh" "$w" "build/cold-$r"
```
