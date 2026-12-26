# Does five-piece training help with six-piece antichess?

Adding 835,584 exact five-piece examples improved accuracy by **3.48 percentage points** on the same 12,288 six-piece boards, and by 2.51 points over repeating smaller examples for the same number of optimizer steps. The biggest net gain came from draws. Correct draw predictions increased by 416, correct wins by 205 and correct losses fell by 193. There is no evidence here of faster proof search.

| Training set | Correct | Accuracy | Draw recall | Log loss | Brier score |
|---|---:|---:|---:|---:|---:|
| Frozen pilot | 8,301 | 67.55% | 27.28% | 0.771 | 0.441 |
| Repeated small boards | 8,421 | 68.53% | 31.88% | 0.722 | 0.419 |
| +512 per five-piece class | 8,600 | 69.99% | 35.55% | 0.699 | 0.405 |
| +8,192 per five-piece class | 8,729 | 71.04% | 44.07% | 0.655 | 0.385 |

The larger model corrected 1,296 previously wrong answers and lost 868 previously correct ones. Ten of twelve classes improved. NNPPPvK and RBPPPvK lost 12 and 14 hits respectively. Ten-bin calibration error fell from 9.97% to 3.25%. Among predictions at least 90% confident, errors fell from 451/4,478 to 128/3,607. This subset also shrank, and these predictions remain unsafe for pruning.

## Design

We reused the [pilot](../neural/) and its frozen classifier, feature map, optimizer, seed, training schedule and tablebase conventions. The common test set comprises the same 12,288 six-piece boards in 12 pawn-containing material classes. No six-piece board enters training. This is a follow-up on a previously inspected benchmark, with no claim of independent replication or generalization to all six-piece classes.

* `frozen` loads the original model trained on 331,776 three- and four-piece boards.
* `repeated` cycles through those same training rows until there are 1,167,360 rows. The last cycle is partial, so earlier manifest entries have slightly higher weight. This controls for optimizer updates.
* `five512` adds 512 boards for each of 102 five-piece material classes to the original rows, for 384,000 examples.
* `five8192` adds 8,192 per class including those 512, for 1,167,360 examples.

The five-piece examples come from an expanded run of the pilot sampler. Because manifest sizes interleave, increasing its quota also advances the random sequence differently for subsequent classes. We discard the smaller boards from the expanded run and read them from the original sample instead. The original five-piece test classes are now **training classes**. Use the frozen model for any previous five-piece benchmark. Never treat an outcome estimate as proof or prune legal moves with it.

## Reproduction

Run `bash bench/neural-next/run.sh` on Linux with the [pilot requirements](../neural/README.md). It checks sample and frozen model digests. The script reuses source definitions in a temporary directory, leaving the pilot untouched. Set absolute paths for `ANTICHESS_TABLES` and `PILOT_TSV` to reuse an existing flat cache and the pilot's `EXTRA=1 KEEP_SAMPLE=1` sample. Outputs go to `build/neural-next` unless overridden with an absolute `OUT`. We used GCC 13.3 and Rust 1.97 on a shared GB10 ARM64 CPU at low priority. Other compiler builds may vary.

[Metrics](metrics.csv) include reserved three- and four-piece classes (splits 1 and 2) and the six-piece panel (split 4). In [paired results](comparison.csv), gained and lost count switches in correctness versus frozen. ECE10 is the sample-weighted absolute gap between accuracy and mean top probability in each of ten equal-width bins. The high subset has top probability ≥0.90. Its confidence sum divided by its size gives mean confidence. [Calibration bins](calibration.csv) are for the serialized [larger model](model.txt). Rows and table files stay local.
