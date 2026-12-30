# Does the number of losing replies predict an opening loss?

**No reliable direction follows from the 15/22 count after 1.c4 Nc6.** A single White win would defeat that defense. We tested the same procedure on [1.e3, a proven White win](https://www.jsbeasley.co.uk/losinge3.htm), and found a larger share of losing replies after 1.e3 Nc6 than after 1.c4 Nc6. The [public explorer](https://antichess.onrender.com/#pgn=c4) lists 1.c4 as unknown.

We used the seven Black moves shared between the [earlier defense screen](../) and this control, excluding 1...b5, where the original test started after additional moves. Each number below is a count of verified Black wins / legal White second moves. Each CPU and GPU search started from the full initial history, with a nominal limit of 12 million slots per target. No saved opening witnesses were supplied.

| Black move | 1.c4 CPU | 1.c4 CUDA | 1.e3 CPU | 1.e3 CUDA |
|---|---:|---:|---:|---:|
| Nc6 | 12/22 | 9/22 | 21/30 | 20/30 |
| a6 | 5/22 | 5/22 | 0/1 | 0/1 |
| c5 | 7/21 | 6/21 | 12/30 | 11/30 |
| c6 | 2/22 | 2/22 | 1/30 | 1/30 |
| e6 | 5/22 | 5/22 | 8/30 | 8/30 |
| g5 | 6/22 | 5/22 | 21/30 | 20/30 |
| g6 | 7/22 | 6/22 | 20/30 | 20/30 |

The 15/22 campaign figure includes additional work outside this test. Even that fraction, 68.2%, is below the control's 70% on the CPU. This is a counterexample to deciding the outcome from a large percentage of losing alternatives. It gives no probability for a win or a draw. The move sets differ, the defenses were selected for an earlier 1.c4 study, and this single control does not calibrate a prediction model.

## Check all results

Run from the repository root on Linux with the [week binaries](../../), gzip and zstd.

```bash
p=bench/deterministic/week/alternatives/control
t=$(mktemp -d)
bash "$p/replay.sh" "$week_bin" "$t/check"
```

The replay regenerates the 334 histories, verifies both engines' witnesses with both independent checkers, compares them with all nonzero results and rejects a disagreement between engines. Its columns are the opening history, legal replies, CPU wins for Black, CUDA wins for Black and wins in their union. The union matched CPU coverage on every row. Each rank directory contains score records, proof files, stage timings and CPU settings. The `*.time` files contain elapsed seconds, user seconds, system seconds and peak KiB.

To repeat the search, use one rank per Linux worker with its resident CUDA service. The programs share each machine with other workloads. Search counts measure these particular budgets and implementations.

```bash
bash "$p/trial.sh" "$week_bin" "$owner" "$rank" "$t/run-$rank"
```
