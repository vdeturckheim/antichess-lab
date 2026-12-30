# Other fifteenth moves

The [15.Kc3 proof](../) covers one move in each line. A separate search
proved twelve additional Black wins across the two lines. Both positions
have 21 legal White moves.

| Line | Other losing moves here | Including 15.Kc3 |
|---|---|---:|
| 14.Rb4 cxb4 | 15.Bb2, Bb5, Rg1, f4 | 5/21 |
| 14.Rd4 cxd4 | 15.Bb2, Bb5, Rg1, Kd3, Kd1, Ke1, f4, h4 | 9/21 |

Use the parent replay for 15.Kc3. This additional offline check enumerates
all White moves, excludes exactly 15.Kc3 and verifies the twelve JSON trees.
It checks that all 40 other histories appear exactly once in the run log.

```bash
week=bench/deterministic/week
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/g4-revisit/c5/siblings/replay.sh" "$t/bin" "$t/proof"
```

The [run log](runs.tsv) follows the split.tsv format in the parent
report. Each fresh Black search used 3,900,000 slots, profile 14,
scale 4 and split depth 4, with WDL disabled. The other 28 searches
gave no complete answer within that budget.
