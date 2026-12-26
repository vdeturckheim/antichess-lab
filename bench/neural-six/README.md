# Transferring exact six-piece labels to other material

Adding exact six-piece labels gave **2,638 more correct predictions over 688,128 boards** than the matched control. Accuracy rose 0.38 percentage points. Ten-bin calibration error fell from 3.95% to 1.62%, but the model recognized 1,166 fewer draws.

| Method | Accuracy | Draw recall | Log loss | Brier score | ECE10 |
|---|---:|---:|---:|---:|---:|
| Frozen | 78.09% | 24.08% | 0.498 | 0.290 | 3.63% |
| Repeat | 78.56% | 22.03% | 0.497 | 0.287 | 3.95% |
| Added | 78.94% | 20.65% | 0.476 | 0.277 | 1.62% |

The gains were uneven. All ten held-out rook classes improved against Repeat, contributing 2,234 of the additional hits. Only five of eleven rook-free classes improved. Rook-free draw recall fell from 29.12% to 26.03%. At ≥90% confidence, Added made 3,935 errors on 336,312 boards. This experiment supports testing ordering, with no evidence yet of faster proofs. The next comparison should oversample draw-rich training material and evaluate both draw recall and time to verified proof.

## Panel

We excluded the 12 [pilot](../neural/) six-piece classes before sampling. We screened the remaining 54 six-piece files in the local cache using 1,024 random positions each and rejected entire classes when a capture dependency was missing. The remaining 21 supported a larger deterministic sample of **32,768 nonterminal positions per class** without skipped probes. These selected classes all contain pawns. Most are five against one. We have no basis for extrapolating to all six-piece antichess.

The [sampler](../neural/sample.rs) reads exact [Lichess antichess](https://tablebase.lichess.ovh/tables/antichess/) labels with Shakmaty Syzygy. We used random placements, no history or en passant rights, and a fresh draw clock. The total of 688,128 comprises 372,945 wins, 84,271 draws and 230,912 losses from the side to move. The draws include 86 cursed wins and 88 blessed losses under the 100-ply convention.

## Test design

Each position is scored once per method out of sample. For the **rook** test we trained on the 11 rook-free six-piece classes. For **other** we reversed the split, training on the 10 rook-bearing classes. We use two separate models per training method. Each excludes its full six-piece test family. Smaller positions can still contain rooks in either fold. Training a predictor on a smaller material class and testing a related larger class is deliberate.

* **Frozen** loads the [previous model](../neural-next/model.txt) trained on 1,167,360 three- through five-piece boards.
* **Repeat** retrains the same architecture from scratch on those boards plus a shuffled subset of them a second time.
* **Added** substitutes the exact six-piece training rows for the duplicates. Both retrains use identical initialization, batch permutations, learning rates, 16 epochs and number of updates within a fold. The training sizes are 1,527,808 and 1,495,040 respectively for the rook and other tests.

[Per-class and pooled results](results.csv) compare serialized models. Gained and lost indicate changes in correctness relative to Repeat. ECE10 is the count-weighted absolute gap between mean top probability and accuracy in ten equal-width bins. The high subset has a top probability of at least 90%. We also publish the [rook](rook.csv) and [other](other.csv) in-memory training evaluations. Checks require agreement on total hits, true draw hits and mean log loss to numerical tolerance. No predicted value participates in pruning, terminal checks or certificate verification.

## Reproduce

Run `nice -n 15 bash bench/neural-six/run.sh` from the checkout root with the [pilot requirements](../neural/README.md). The run used one low-priority ARM64 CPU worker on a GB10 with GCC 13.3 and Rust 1.97. Set `ARCH_FLAGS=-march=native` on x86. Set `ANTICHESS_TABLES` to an absolute path to a flat cache to reuse existing tables. The [base manifest](../neural/SHA256SUMS) and [additional manifest](tables.sha256) together select 886 files totaling 6,557,997,920 bytes. Missing files are fetched only during reproduction. No raw labels or tables are included.

The script rebuilds both folds and checks the combined sample digest. The output directory defaults to `build/neural-six` and can be changed with an absolute `OUT`. Each model file uses the [C++ inference interface](../neural/oracle.hpp). For the held-out results, always use `rook-*.txt` on a board containing a rook and `other-*.txt` on boards without one.
