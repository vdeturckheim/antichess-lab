# How far can Black get after 7...Bh3?

Black needs wins against **all** legal replies to one chosen eighth move in each [position](../keys). None of these four positions has a completed Black strategy in this experiment. Every row here is for the 4...Qxd7 plan.

| White choices on moves 5 and 8 | Black moves tried | White ninth moves across them | Black wins | White wins | Unresolved | Black moves ruled out |
|---|---:|---:|---:|---:|---:|---:|
| Na3, Nxh3 | 19 | 414 | 165 | 7 | 242 | 7 |
| Na3, gxh3 | 19 | 379 | 141 | 7 | 231 | 5 |
| Nc3, Nxh3 | 19 | 396 | 232 | 8 | 156 | 5 |
| Nc3, gxh3 | 19 | 360 | 216 | 5 | 139 | 4 |
| Total | 76 | 1,549 | 754 | 27 | 768 | 21 |

The first pass retained 738 Black and 27 White wins at this depth. Reading back the checked trees from the continuing searches on the four workers added 1, 4, 4 and 7 Black wins respectively. All 16 additions were direct hits. Combining the deeper histories produced no further ninth-move win in this snapshot. These are counts of full histories, including positions that may transpose. One White win rules out a Black move even if many other replies lose.

The most nearly covered non-forcing choice is **5.Nc3 Nxa2 6.Nxa2 Qxd2 7.Kxd2 Bh3 8.gxh3 Nh6**. Black wins against 18 of 19 replies. [9.c5](../qc2/) remains open. This ratio says nothing about the likelihood that Black can win against 9.c5.

## Check the counts and the strategies

From the repository root on Linux with the [week tools](../../../) and zstd, run

```bash
d=bench/deterministic/week/recovery/qb3-b5/ninth
t=$(mktemp -d)
bash "$d/replay.sh" "$week_bin" "$t/check"
cat "$t/check/3/coverage"
```

The script generates all responses with compulsory captures, checks membership and uniqueness, and replays both batches with two independent rule engines. It substitutes the 2.Qa4 history for 2.Qb3 and checks every proof again. Each coverage file reports Black's move in UCI, the count of legal White moves, Black wins, White wins and unresolved histories. The totals file uses the table columns above with a zero-based row number. The two sets of trees per worker reproduce the result without the live search databases. They do not reproduce the timing or order of a concurrent search.
