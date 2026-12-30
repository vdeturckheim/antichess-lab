# 21...Nh8 loses to 22.g6

White wins after **20.e4 Rd2 21.Bxd2 Nh8** in the [17.g4 study](../). The [stream](strategy.zst) starts with 22.g6. Two independent checkers agree on 3,098,633 distinct states, 1,931,910 White moves and a maximum continuation of 172 plies. The unfolded tree has 32,129,913,407,134,433,442 visits. Shared positions account for much of that number.

The same strategy passed full-history replay after all three prefixes below. The programs start at the initial antichess array in each case. The common continuation is 19.g5 Ng6 20.e4 Rd2 21.Bxd2 Nh8.

```text
15...Ka5 16.Kc3 Ne7 17.g4 Kb4 18.Kxb4 Rhd8
15...Ne7 16.Kc3 Ka5 17.g4 Kb4 18.Kxb4 Rhd8
15...Ka5 16.Kc3 Kb4 17.Kxb4 Ne7 18.g4 Rhd8
```

The discovery search had left 506 candidate exits at three and four pieces. [Finishing the strategy](search.log) required 10,237,755 guide steps. The stored artifact is an explicit strategy. No table value is needed to check it. The search ran on worker D. The intermediate discovery files are outside this replay package.

From the repository root on Linux with the [week tools](../../../../../../build.sh), Bash and zstd, run

```sh
week=bench/deterministic/week
d=$week/recovery/strike/ten-g3/e5/ka5/nh8
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/white" "$t/nh8"
```

Together with the earlier 13 victories, White now has verified wins against 14 of 18 Black replies after 21.Bxd2. The remaining moves are 21...Ne7, 21...Nf4, 21...h5 and 21...h6. Either pawn move allows the same capture on h6, en passant after the double step. That observation supplies no verdict.
