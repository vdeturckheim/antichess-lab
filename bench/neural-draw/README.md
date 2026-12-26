# What does draw weighting buy in six-piece antichess?

A cheap decision rule captured most of the gain in draw F1. Giving the draw probability triple weight at decision time raised F1 from **28.89% to 43.71%** on the existing V3 model. Retraining with triple weight on draws reached 43.95%. Both lost more than four points of overall accuracy. Neither result establishes a proof-search speedup.

| Method | Accuracy | Draw precision | Draw recall | Draw F1 | Log loss | Top ECE | Draw ECE |
|---|---:|---:|---:|---:|---:|---:|---:|
| V3 | 78.94% | 48.12% | 20.65% | 28.89% | 0.4755 | 1.62% | 1.14% |
| V3 threshold | 74.52% | 32.50% | 66.74% | 43.71% | 0.4755 | 1.62% | 1.14% |
| Weighted | 74.67% | 32.60% | 67.40% | 43.95% | 0.5256 | 3.69% | 10.70% |
| Corrected probabilities, weighted decisions | 74.67% | 32.60% | 67.40% | 43.95% | 0.4712 | 1.43% | 1.22% |
| Corrected probabilities and decisions | 79.25% | 48.67% | 22.63% | 30.89% | 0.4712 | 1.43% | 1.22% |

**False alarms matter.** Weighted training found 56,798 of 84,271 draws but also called 117,409 decisive positions draws. V3 with the cheaper threshold found 56,244 draws with 116,816 false alarms. The threshold performed better on draw F1 in the rook fold and worse in the rook-free fold.

Correcting both probabilities and decisions gained 2,137 correct predictions overall against V3. The rook-free fold gained 2,206 and the rook fold lost 69. Accuracy improved in 11 of 21 classes and draw F1 improved in nine. This is one seed on a previously examined panel, so these small effects warrant fresh material before adoption. Treat every prediction as an ordering hint. Never use a predicted draw to stop proof search.

## Design

We matched [V3](../neural-six/) on the complete sample digest, training schedule, initialization and material splits. The 688,128 exact test labels span 21 six-piece classes. Each fold excludes its entire target six-piece family from training. The two folds hold out boards with rooks and boards without rooks respectively. Smaller training positions can contain rooks in either fold. The sampling bias toward pawn-containing and five-against-one material remains.

* **V3** uses the published six-piece `added` weights and ordinary maximum-probability decisions.
* **Threshold** compares `(win, 3 × draw, loss)` at decision time, keeping V3 probabilities unchanged.
* **Weighted** multiplies the full cross-entropy gradient by three on every draw example, including smaller positions. Other examples are unchanged. The stored V4 weights produce these raw, biased probabilities.
* **Correction** divides the weighted model's draw probability by three and renormalizes all three probabilities. This reverses the nominal class reweighting, with no guarantee of exact calibration. We report decisions using both the uncorrected scores and the corrected probabilities.

[The evaluator](evaluate.cpp) separates decisions from probabilities. Accuracy and draw metrics count decisions. Natural log loss, summed multiclass Brier score and calibration use the stated probabilities. Top ECE bins the maximum probability against correctness of the corresponding maximum-probability class. Draw ECE bins draw probability against empirical draw frequency. Each uses ten equal-width bins and count-weighted absolute gaps. These measures stay fixed when only the decision rule changes. Precision is reported as zero for a class with no draw calls. [Full results](results.csv) include class-level counts.

## Reproduction

Run `nice -n 15 bash bench/neural-draw/run.sh` with the [V3 prerequisites and table cache](../neural-six/README.md). Set `ANTICHESS_TABLES` to the absolute flat cache path. Output defaults to `build/neural-draw` unless an absolute `OUT` is set. The native run used one low-priority GB10 CPU worker, GCC 13.3 and Rust 1.97. No table files or raw labeled rows are redistributed.

The script reuses the V3 sampler and trainer source in a temporary build, checks the combined sample digest before fitting, and [checks](check.sh) the serialized predictions against V3 and the in-memory training measurements. A second replay using the separately generated six-piece panel reproduced the complete CSV byte for byte. For inference with the [C++ oracle](../neural/oracle.hpp), use `rook-draw.txt` on the held-out rook-bearing boards and `other-draw.txt` on the held-out rook-free boards. Apply the correction above when using the probabilities.
