# Recovering an early reply from a strategy that stopped at tables

White now wins **15 of 18** replies to [19.Nh3](../). The new win is **19...Ng8 20.h5**. The difficult continuation is 20...e5 21.f4 exf4 22.Nxf4. Array and bitboard replay from both a-pawn histories accepted a strategy with 281,237 states, 152,358 White decisions and a maximum of 126 further plies from 19...Ng8.

There is also a win against **19...Ng4 20.fxg4 e5 21.Rh2 Bh6**. White answers 22.Kc3 Bxc1 23.Rxc1. The strategy has 1,373,456 states and 861,558 White decisions. It covers the move orders 23...e4 24.g5 f6 25.gxf6 and 23...e4 24.g5 f5 25.gxf6 en passant. Together with the previous answers this gives 13 wins against 14 replies to 21.Rh2. The remaining reply is 21...f5. Neither this line nor the 19...Ne4 or 19...Ne8 line is settled here.

## Where to resume a stalled plan

The planner can propose wins by reaching favorable WDL labels. Completion then has to find enough legal moves to dispense with every label. The first 20...e5 plan took 11.52 seconds and 15,299,044 expansions with a five-piece cutoff, 26.5 million slots and pruning through six pieces. Direct completion stopped on an unavailable or adverse table result after 11,883,692 steps.

We tried two strategies for salvaging this work.

* **Extend individual exits.** [lower.cpp](lower.cpp) keeps the initial plan and dynamically starts smaller independent searches at distinct table exits. It tries to move the cutoff to three men. It writes only candidate move histories. If a candidate fails, completion still has to supply that branch. At 3,600 slots per exit it found candidates for 2,532 of 3,136 exits in 3.52 s. At 40,000 it reached 2,939 in 10.65 s. Both completions exhausted their [respective budgets](lower.tsv). In the Bh6 line, the same technique applied to a four-piece plan generated continuations at 158 of 184 exits in 0.63 s. This one completed and passed verification.
* **Restart before the exits.** The five-piece proposal still identifies useful sacrifices. Follow the 20...e5 candidate as far as 22.Nxf4. Of 6,031 proposed paths, 5,381 passed through 22...e6. Keep 23.Nxe6 fxe6 24.a3 Bxa3 25.Rxa3 and split again. The two largest continuations were 25...e5 and 25...Ne7. Further splits at moves 28 and 30 left tractable roots. We replaced whole branches with 27 independent three-piece strategies and 52 compact proofs. The join covers all legal replies and combines the result with earlier answers. A strategy from a board in one history is only a suggestion until replayed from the receiving history.

The [27 successful subsearches](search.tsv) expanded 63,147,368 positions, with 46.85 seconds of [summed wall time](times.tsv) including completion and checks. The three Bh6 searches expanded 6,720,781 positions before extending exits. Their sum was 52.87 seconds, including extension. [Assembly times](joins.tsv) for the two new roots start at 20...e5 and 21...Bh6. These figures describe selected runs on a shared GB10 CPU. They exclude earlier failures, compact searches, the initial plan, final 19...Ng8 join and alternative history replay.

## Run from a Linux checkout

Quick offline replay requires neither GPU nor tables. Both complete histories must yield the [expected summaries](results.tsv).

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/c6/bc8/follow
t=$(mktemp -d)
mkdir "$t/tools"
CERT_NODES=2000000 bash "$week/shortcut/build.sh" "$t/tools/jobs"
bash "$week/recovery/pawn/nh4/build.sh" "$t/tools" "$t/white"
bash "$d/replay.sh" "$t/white" "$t/replay"
```

To regenerate the new graph searches and joins, provide local antichess tables through `WDL` as described in the [pilot guide](../../../../../../recovery/strike/ten-g3/pilot/). The script reuses shipped compact proofs and the previously checked adjacent wins. It recomputes the seed, extends the Bh6 exits and compares both final move streams byte for byte. Other table coverage can change search decisions.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/regenerate.sh" "$t/pilot" "$t/search"
```
