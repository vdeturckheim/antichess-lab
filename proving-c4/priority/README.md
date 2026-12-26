# Can a short search predict a proof?

**1.c4 b5 2.cxb5 d6 remains unresolved.** A paired search of the ten outstanding White third moves found 110 independently replayed White wins after particular Black responses. The strongest concentration is 3.a4, where White wins against 22 of 27 Black replies. To rule out this Black defense through 3.a4 we still need wins against Nd7, Nc6, Na6, Bd7 and Bh3. To prove a Black win through 2...d6 we need just one winning Black reply per outstanding third move.

## Counterexamples

For each of the following White choices we tested every legal Black response with both target colors. The number of White wins counts Black options we can now eliminate. No Black search at this depth returned an accepted strategy.

| White move | White wins | Black replies |
|---|---:|---:|
| 3.Na3 | 11 | 27 |
| 3.Qc2 | 13 | 27 |
| 3.Qa4 | 11 | 27 |
| 3.a3 | 11 | 27 |
| 3.a4 | 22 | 27 |
| 3.b3 | 12 | 27 |
| 3.b4 | 17 | 27 |
| 3.f4 | 13 | 27 |
| 3.g4 | 0 | 1 |
| 3.b6 | 0 | 2 |

For the two moves with compulsory captures we then tested every White fourth move after each capture. Black wins against 9/22 after 3.g4 Bxg4, 5/21 after 3.b6 axb6 and 9/21 after 3.b6 cxb6. These 23 wins have a different denominator from the 110 above. No branch with incomplete coverage is classified as drawn.

## Ranking experiment

We ran two direction-specific probes with 900,000 slots per position. We excluded trials in which either proof number reached zero during the probe. The remaining task is to predict whether a fresh, longer run for the same side produces an accepted strategy. The targets are resource-bounded search successes. A negative label makes no assertion about the board value.

A C++ logistic regression uses the logarithms of one plus each target-oriented proof and disproof number, generated moves per expansion, hits per slot used, log of one plus the cutoff statistic, visits per slot used and expansions per slot used. Features are standardized on the training fold. The model uses fixed L2 regularization of 0.04 and 600 full gradient steps. All trials from the same White third move are withheld when scoring that move. The deeper test uses only six-ply training rows and masks all test labels before fitting.

| Evaluation | Trials | Accepted | Learned AUC | Smaller target proof number AUC |
|---|---:|---:|---:|---:|
| Six plies, 61 million slots | 247 | 14 | 0.8323 | 0.6663 |
| Seven plies, 86 million slots | 96 | 7 | 0.5618 | 0.5265 |

AUC measures how often a positive trial outranks a negative, counting ties as half. The change in depth also changes the sampled branches, player to move and budget. Every positive training example favors White and every positive deeper example favors Black. The small number of successes and weak transfer give insufficient support for adopting the model as the default. No time-to-proof improvement has been established.

## Reproduce

Run from the repository root with a C++23 compiler, Bash, gzip and tar.

```sh
bash bench/c4root/check-d6.sh
bash proving-c4/priority/replay.sh
bash proving-c4/priority/check.sh
```

The [archive](duel.tar.gz) contains 133 strategy streams and the replay manifest. The [raw log](trials.csv.gz) includes all 1,132 searches, including probes. With DAG-only output the JSON status can say rejected even if a separate stream checks successfully. Use the final replayed column. The [training](train.csv) and [test](test.csv) tables use W or B plus the one-based input row as the ID.

For fresh searches use a clean Linux AArch64 checkout and run `bash proving-c4/priority/search.sh`, then `bash proving-c4/priority/pack.sh`. The latter writes under build/c4root. The worker wrapper resumes existing CSV files. Use a separate clean build for changed settings. The runs here used the [optional mixed table index](../mixed-tt/) on remote GB10 hardware. The timings in the raw log measure solver calls under concurrent load and exclude external replay.
