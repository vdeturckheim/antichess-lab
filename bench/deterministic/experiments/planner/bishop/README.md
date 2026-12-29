# An antichess shortcut for bishops that cannot be captured

When the other player has only bishops on one square color, that player can never take a bishop on the other color. The target player might still win by stalemate. With `BISHOP_FILTER=1`, depth-limited Compact can abandon such a line while searching for a win for the target. It marks the exclusion the same way it handles a depth limit. An exclusion is never a verified result. This heuristic can miss wins.

## Did it transfer?

Three difficult [examples](probe.tsv.gz) motivated the filter. They arise along the 15.a3 line after 22.cxb7 and two possible pawn moves followed by king promotion. We then tested the 92 earlier unresolved promotion histories from the [105 and 750 history trials](../promotions/). Each history was searched twice with Black as target, profile 13, depth 90, 21 cache bits, zero scale and slack, and 48 million slots. Four Linux workers each took 23 of the 92. Worker A also ran the three examples. A and C ran the filter first. B and D started with the baseline.

| Sample | Baseline wins | Filter wins | Baseline expansions | Filter expansions |
|---|---:|---:|---:|---:|
| Three examples | 0 | 3 | 140,228,247 | 9,332,694 |
| Earlier unresolved cases | 4 | 4 | 3,721,436,759 | 3,326,215,010 |

The filter cut expansions by 10.6% on the larger sample and found the same four wins. One filtered search rejected a candidate. Only the independently checked wins count. [Raw trials](paired.csv) include all attempts. The [baseline](0.tsv.gz) and [filtered](1.tsv.gz) certificates preserve the full move histories.

## Replay and repeat

From the repository root on Linux, run the first block to replay the stored evidence and recompute the counts. The second block repeats search in a fresh directory. The optional `ID` setting selects a worker's original partition.

```bash
p=bench/deterministic/experiments/planner
w=$(mktemp -d)
bash bench/deterministic/build.sh "$w/bin"
bash "$p/seeded/build.sh" "$w/dual"
bash "$p/bishop/verify.sh" "$w/bin" "$w/dual/audit"
```

```bash
bash "$p/promotions/batch-build.sh" "$w/native"
WORKERS=5 ORDER='1 0' bash "$p/bishop/run.sh" "$w/bin" "$w/native/weighted" "$w/dual/audit" "$w/trial" >"$w/trial.csv"
```
