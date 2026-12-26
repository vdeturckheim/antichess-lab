# How far do learned antichess outcomes transfer?

A small network trained on **331,776 three- and four-piece positions** predicted the correct side-to-move outcome on 81.78% of 52,224 unseen five-piece boards. Accuracy fell to 67.55% on a smaller, pawn-heavy six-piece test. Draws are especially difficult. These results support testing move ordering. They do not establish an improvement in time to proof.

![Full-model accuracy and draw recall for three through six pieces. Draw recall drops from 58.53% to 27.28%.](figures/transfer.svg)

*The six-piece sample is pawn-heavy. The [paired ordering study](fairy.md) measures whether predictions reduce time to a verified proof.*

## Held-out material

Each row below uses material classes excluded from training. The prior always predicts the most frequent training outcome, a win. The material network sees piece counts and whether either side has just one piece. The full network also sees pawn progress, centrality, mobility, mandatory captures, promotion availability and approximate sacrifice targets. Both networks have the same shape, optimizer and seed. The material control sets the other 48 inputs to zero.

| Pieces | Classes | Positions | Prior accuracy | Material accuracy | Full accuracy | Full log loss | Draw recall |
|---|---:|---:|---:|---:|---:|---:|---:|
| 3 | 18 | 13,824 | 56.38% | 59.61% | 86.22% | 0.309 | 58.53% |
| 4 | 81 | 41,472 | 57.04% | 61.10% | 86.98% | 0.298 | 51.67% |
| 5 | 102 | 52,224 | 55.62% | 59.85% | 81.78% | 0.429 | 32.07% |
| 6 | 12 | 12,288 | 48.96% | 55.30% | 67.55% | 0.771 | 27.28% |

[Raw metrics](../bench/neural/metrics.csv) give natural-log loss, the sum of squared errors across the three probabilities averaged over boards, and confusion counts. In each two-letter column the first letter is the exact label and the second the prediction.

High confidence can be misleading. On six-piece boards with a top probability of at least 90%, the network averaged 97.45% confidence but was right only 4,027 times in 4,478 attempts. Even this restricted set contained **451 wrong decisions**. Of 2,478 six-piece draws, the model recognized only 676. See the [confidence bins](../bench/neural/calibration.csv).

## Experiment design

The [sampler](../bench/neural/sample.rs) placed pieces on distinct squares, excluded pawns on promotion ranks and chose the side to move randomly. It rejected duplicate FENs and terminals before probing. Positions have no en passant square, a zero halfmove clock and no previous history. Some may never arise in play. The sampler assigns the first side in a material name to White and uses a fixed count per class. It does not sample from a distribution of real games.

The labels come from the public [Lichess antichess tables](https://tablebase.lichess.ovh/tables/antichess/) read with [Shakmaty Syzygy](https://docs.rs/shakmaty-syzygy/0.28.1/). A cursed win or blessed loss counts as a draw under the 100-ply rule. The sampler aborts on unavailable probes. All six-piece tests use selected classes containing pawns. Their material distribution differs from the smaller boards, so the accuracy drop cannot be attributed solely to piece count.

In sorted manifest order every seventh class of each training size was withheld, starting at index zero. The remaining 108 three-piece classes contribute 768 examples each and 486 four-piece classes contribute 512 each. The five-piece sample uses 512 per class and the six-piece sample 1,024. We fitted a feed-forward classifier with 64 features, 32 rectified linear units and three softmax outputs using Adam for 16 epochs with batches of 256. We kept the same weights for both larger tests. No search result, clock or opening label is an input.

Five sequential passes over the held-out five-piece boards had a median mean latency of approximately **231 ns per board** on one shared GB10 ARM64 CPU thread, including feature extraction from the bitboards. [Timing log](../bench/neural/timing.log). This excludes model loading and any move generation done by a surrounding solver.

## Did predictions help the solver?

In the [matched search experiment](../bench/guidance/), ordering moves by predicted outcome added one five-piece proof that an ordinary shuffle also found. The same policy missed two six-piece proofs and increased elapsed time. We kept ordinary ordering as the default.

A [separate cost model](../bench/learn-cost/) chose which six-piece positions to attempt first. It produced 1,426 independently checked strategies in 15.27 seconds against 617 in 10.83 seconds for a hand-written rule, using almost identical search budgets. These are positions from one opening. The next test should measure time to finish a whole parent, including training and scoring. A single difficult defense can keep the parent open even after every easy job succeeds.

[Native code, model and reproduction instructions](../bench/neural/)

## Follow-up experiments

[Adding five-piece training](../bench/neural-next/) raised six-piece accuracy to 71.04% and draw recall to 44.07%. [Ordering by the new predictions](../bench/guidance/#retraining-with-five-piece-examples) still failed to beat ordinary search on verified coverage.

[Equal-time CPU scheduling](../bench/learn-time/) counted only proofs replayed before the deadline. With fresh training included, the learned queue led in 14 of 15 paired trials at 2.5 seconds. The offer rule led in aggregate at 0.5 seconds. On a separate [CUDA retry workload](../bench/c4gpu/early/retry/), a simple ranking by prior proof number outperformed a learned frequency table. The models, positions and budgets differ across these experiments.

[Training on six-piece positions](../bench/neural-six/) improved accuracy from 78.56% to 78.94% against a matched training control on 21 new material classes. The frozen model already reached 78.09% on this sample, so the earlier 71.04% result on different boards cannot serve as its baseline. Calibration improved and draw recall declined. These measurements leave the proof search defaults unchanged.

## Draw recognition and proof scheduling

On the same 688,128 boards, [weighting draws](../bench/neural-draw/) in training improved draw recall from 20.65% to 67.40%. Two thirds of its draw calls were false alarms. A cheaper change to the decision threshold nearly matched that recall. Correcting the weighted probabilities before choosing a label gave the best overall accuracy, 79.25%, with much lower draw recall at 22.63%.

In a separate [live proof-cost test](../bench/cost-wdl/), adding five estimates from the smaller-board predictor covered 30 more distinct roots over two move orders. Dispatch through replay took slightly longer even with scoring time excluded. Retain the original scheduler and keep every neural estimate outside the proof checker.
