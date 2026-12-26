# Can Fairy-Stockfish or a neural network speed up antichess proofs?

**Keep plain move ordering as the default for these jobs.** We asked depth-first proof-number search (DFPN) to prove Black wins on 64 six-piece positions from the 1.c4 campaign. Across three move-order seeds, all three methods proved exactly the same 49 positions. Fairy-Stockfish reduced search work by 0.62% and the neural network by 5.59%. Including guidance and replay, their summed trial times rose by 10.05% and 112.13% respectively.

![Stacked bars split search arcs and trial times between 45 unresolved and 147 verified attempts for each method. The neural run used the fewest arcs and took the longest.](figures/fairy.svg)

*Figure 1. Each bar combines the same 192 attempts. A position appears once per seed. Durations sum individual trials on a shared GB10 and can overlap in real time.*

## Where the savings went

The 45 unsuccessful attempts consumed **67.5 million arcs per method**. All reached the 1.5 million arc budget. That leaves 147 successful attempts on which a better move order could save work without changing coverage.

| Ordering | Arcs on verified trials | Seconds on verified trials | Arcs on all trials | Seconds on all trials |
|---|---:|---:|---:|---:|
| Plain | 20,845,148 | 5.458 | 88,345,148 | 18.831 |
| Fairy-Stockfish | 20,295,956 | 6.547 | 87,795,956 | 20.724 |
| Neural | 15,905,341 | 6.878 | 83,405,341 | 39.945 |

On successful trials alone, the neural method saved **23.70%** of plain DFPN's arcs. Even there it took 1.42 seconds longer in aggregate. The largest time difference came from unresolved positions. Those trials took 33.07 seconds with neural guidance against 13.37 seconds with plain ordering, despite identical arc counts. An arc counts a stored move edge. Its cost depends on how the solver chooses that move.

Fairy hint acquisition took 1.679 seconds in total. That is nearly as large as the entire 1.893-second gap to plain ordering. Subtracting it would still leave a small deficit. That subtraction is only arithmetic. A persistent cache changes memory use and can help only when hints are reusable.

### Two positions explain why averages hide useful advice

In [seed 217](../bench/fairy/results/six217.csv), neural ordering reduced ID 45 from 1,429,614 arcs to 863,078. It finished in 306 ms against 335 ms for plain. On ID 36 Fairy increased work from 42,840 to 217,317 arcs and time from 20 to 76 ms. Both methods could help or hurt. Across all 192 paired attempts, Fairy used fewer arcs than plain 98 times and more 16 times. Neural used fewer 110 times and more 27 times. The remaining pairs tied.

ID 45 also illustrates an opportunity outside move ordering. In [IDs 43, 45, 47, 49 and 51](../bench/c4gpu/leaves/sample.txt), White has a different piece on g8, including a non-royal king. Black's only legal move is the mandatory rook capture d8g8. All five reach the same board. At the root there is nothing to rank. In this family, a coordinator can [share the continuation](search-methods.md) and replay it against each original position. That removes duplicate work before paying for a prediction.

## What each method knew

The [solver](../bench/hard-search/discount.cpp) searched for a winning Black strategy on either turn. For a Black decision, one winning choice suffices. For a White decision, every legal reply needs a continuation. An attractive playing line may omit the reply that dominates the cost of a certificate.

* **Plain** uses a deterministic permutation of legal moves keyed by the position and seed.
* **Fairy** queries [Fairy-Stockfish at the pinned revision](https://github.com/fairy-stockfish/Fairy-Stockfish/tree/4779441312a5ddfbee5e340ce46a6b95d23cd421) once per trial in antichess mode. The engine uses classical evaluation, one thread, a 16 MiB hash, five principal variations and a 10,000-node budget. The [hint loader](../bench/fairy/hints.hpp) checks the suggested move and up to 16 plies of each variation against the lab's legal moves. At matching boards, those choices move to the front.
* **Neural** uses the [original three- and four-piece model](neural.md). The [ordering hook](../bench/guidance/order.hpp) ranks children by the opponent's predicted loss probability minus win probability. It runs on eligible lists at layers zero and one, including positions after captures and pawn moves, with at most six pieces. The CSV's `rank_calls` counts ranked lists for neural and book hits for Fairy. It does not count individual network evaluations or UCI nodes.

All modes keep the full legal move set. The [independent verifier](../bench/hard-search/check-dag.cpp) checks strategy streams against the original position, including mandatory captures, all defender replies, terminal conditions, cycles and the quiet-move clock. No tablebase or imported proof supplied a verdict. An exhausted budget leaves the result **unknown**.

## What carries over to the opening?

A [separate White search](../bench/fairy/results/gaps.csv) tried 14 [continuations](../bench/fairy/kd1.paths) after [11...Kd8 12.Kd1](../proving-c4/kd8/). Two pairs transpose, leaving 12 distinct [FENs](../bench/fairy/gaps.txt). Fairy received 50,000 nodes per query. All 42 trials consumed three million arcs each without producing an independently replayed win. The neural hook could activate only in smaller descendants. This comparison says little about neural evaluation of the opening itself. The [deeper engine traces](../bench/fairy/) were a separate exploratory exercise.

Two earlier findings help interpret this result.

1. On a different panel of 12,288 six-piece boards, [adding five-piece labels](../bench/neural-next/) improved classification accuracy from 67.55% to 71.04%. In the [earlier ordering experiment](../bench/guidance/), the updated model still missed one plain success at the larger limit when used after resets. Predicting the outcome gives no direct estimate of how many replies must be certified.
2. The earlier [plain run](../bench/guidance/six-large.csv) verified 44 positions at seed 27. The present [seed-27 run](../bench/fairy/results/six.csv) verifies 49 even with guidance off. The five added IDs form the single forced-capture family above. The [present build](../bench/fairy/run.sh) enables `HARD_FREEZE`, which preserves a selected witness when a node first settles. The [earlier build](../bench/guidance/run.sh) omitted it and used different compiler flags. These runs cannot isolate the cause of the change. Only the within-build comparisons estimate the effect of ordering.

**Next test.** Route engine calls to unresolved decisions shared by multiple parents. Compare a coordinator that groups forced continuations against the same coordinator with cached Fairy hints, then add a model trained on certificate cost. Hold out entire transposition families. Match elapsed budgets and peak memory. Count newly verified parents and time through replay, including the cost of hints, unsuccessful searches and cache construction.

## Evidence and reproduction

The [sample](../bench/c4gpu/leaves/sample.txt) consists of the first 64 entries from a 5,792-position queue. The same families recur across seeds. These observations do not support a general claim about all antichess positions. Modes rotated within each position on one shared GB10. Seeds 89 and 217 overlapped. Trials include solver invocation, hint acquisition and replay on success. Compilation and persistent UCI engine startup are excluded. There is one timing observation per configuration and position.

Follow the [Linux ARM64 build and run instructions](../bench/fairy/README.md) for the pinned engine, solver and White specialization. Set `SAVE` to an existing output directory to retain successful strategy streams. The raw logs for [27](../bench/fairy/results/six.csv), [89](../bench/fairy/results/six89.csv) and [217](../bench/fairy/results/six217.csv) support the following check from the repository root. It validates matched outcomes and prints verified count, total arcs, total microseconds, hint microseconds, successful arcs and successful microseconds.

```bash
awk -F, '
FNR == 1 { next }
{
    k=$2
    if ($1<1 || $1>64 || k!~/^(plain|fairy|neural)$/ || $3!~/^(27|89|217)$/) bad=1
    if (++seen[$1,k,$3] != 1 || $4 != 1500000) bad=1
    if (($1 in status) && status[$1] != $5) bad=1
    status[$1]=$5
    trials[k]++
    arcs[k]+=$8
    elapsed[k]+=$6
    hints[k]+=$7
    if ($5=="verified") { wins[k]++; work[k]+=$8; timeok[k]+=$6 }
    else if ($5!="unknown" || $8!=$4) bad=1
}
END {
    if (trials["plain"]+trials["fairy"]+trials["neural"]!=576) bad=1
    for (k in trials) {
        if (trials[k]!=192 || wins[k]!=147) bad=1
        print k,wins[k],arcs[k],elapsed[k],hints[k],work[k],timeok[k]
    }
    exit bad
}' bench/fairy/results/six{,89,217}.csv
```
