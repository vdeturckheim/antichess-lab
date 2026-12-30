# Only 20.Ba6 remains after 19.Kb4 Kd7

The [preceding results](../kd3b1/) left one candidate on move 19
after the b1 retreat and the d6 sacrifice. This experiment follows
that move, **19.Kb4**, and tests **19...Kd7**. Black has verified
wins against **20 of 21** legal White replies on this exact history.
The last one is open.

```text
1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5 9.Kc3 Qc7 10.Na3 Qxh2
11.Rxh2 d5 12.Rxh7 Rxh7 13.cxd5 c4 14.Kxc4 Rh3
15.Nxh3 Bxh3 16.gxh3 Kd8 17.Nb1 Nh6 18.d6 exd6
19.Kb4 Kd7

5b2/1p1k1pp1/3p3n/8/1K6/4P2P/5P2/1N3B2 w - - 2 20
```

After **20.Ba6**, Black has only **20...bxa6**. White then has
15 moves. Black wins against 21.Nc3, e4, Ka5, Kb5 and Kc5.
The ten remaining moves for this experiment are **21.Na3, Nd2,
Ka3, Ka4, Kb3, Kc3, Kc4, f3, f4 and h4**.

### How the two sacrifices meet

```text
20.Kc5 dxc5 21.Ba6 bxa6
20.Ba6 bxa6 21.Kc5 dxc5
```

Switching the order of those captures gives the same position.
For the first line, the [scout](gpu.tsv) covered 12 of 13 White
choices after 20...dxc5. A larger search covered 21.Ba6. That
winning strategy could be tried in the second line by changing its
first Black move from bxa6 to dxc5. The checker repeats the whole
strategy from the second history. Both lines remove the White king
and bishop, in different orders.

The [CPU requests](request.tsv) used the [pilot](../../../../../recovery/strike/ten-g3/pilot/)
targeting Black, positive sign and six-piece pruning. The initial
20,000-step budgets were for candidate extraction. With missing
choices deferred and reset depth 14, the plan after 21.Ba6 took
12,531,845 calls and left one choice unresolved. Resuming the
unfinished proposal at depth 48 took 6,212 calls and gave 4,042,636
states. A separate search after 21.Kb5 completed in 16,189,604
calls and gave 4,879,996 states. The first completion budgets
were 22M and 21.7M, respectively. All [checked counts](checked.tsv)
come from the final strategies.

### Independent replay

With Linux, Bash, zstd and the [week binaries](../../../../../build.sh),
run from the repository root

```sh
d=bench/deterministic/week/alternatives/bc6/joint/retreat/kb4
bash "$d/replay.sh" "$WEEK_BIN" new-kb4
```

The script enumerates the legal moves, checks all 34 short proofs,
builds the strategy for 20.Kc5, tries the transposition and replays
all three larger strategies with independent mailbox and bitboard
checkers. The ten missing histories are written to `new-kb4/gaps`.
The strategy table in `new-kb4/cuts` and short witnesses in
`new-kb4/trees` can be reused. The reported coverage is for the
listed [history](key) only. Importing any of these moves under
another history requires fresh replay. None of these tests decides
the result after 19.Kb4.
