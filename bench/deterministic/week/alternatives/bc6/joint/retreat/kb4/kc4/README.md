# 21.Kc4 loses to 21...d5

This resolves one of the ten unknowns in the [19.Kb4 experiment](../).
For the same history, Black now wins against six of the 15 White
choices after 20.Ba6 bxa6. The remaining nine are 21.Na3, Nd2, Ka3,
Ka4, Kb3, Kc3, f3, f4 and h4. They are open in this experiment.

```text
1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5 9.Kc3 Qc7 10.Na3 Qxh2
11.Rxh2 d5 12.Rxh7 Rxh7 13.cxd5 c4 14.Kxc4 Rh3
15.Nxh3 Bxh3 16.gxh3 Kd8 17.Nb1 Nh6 18.d6 exd6
19.Kb4 Kd7 20.Ba6 bxa6 21.Kc4

5b2/3k1pp1/p2p3n/8/2K5/4P2P/5P2/1N6 b - - 1 21
```

Black chooses **21...d5**. White must take the pawn. After
**22.Kxd5 Bd6** both captures are forced, **23.Kxd6 Kxd6**.
White can now play **24.Nc3, Na3, Nd2, e4, f3, f4 or h4**.

## From seven plans to a checked strategy

The [GPU batches](gpu.tsv) include trials outside this line.
The main CPU search split on the seven White moves after 23...Kxd6.
All seven [requests](request.tsv) used the [pilot](../../../../../../recovery/strike/ten-g3/pilot/)
targeting Black with positive sign and six-piece pruning. The small
initial completion budgets were used to collect proposals. Six
of the seven choices had four-piece exit plans at profile 13,
scale 8 and 9.44M slots. The first search on 24.Nd2 ended without
a plan. Profile 14 and scale 1 gave two different ways forward.

* A five-piece plan at 7.6M slots for 24.Nd2 was combined with
  the other six. Completion still had work left at the 39.1M
  call cap. This run provides no outcome.
* The four-piece plan at 12.8M slots for 24.Nd2 gave a
  [combined set of 2,150 paths](plan.zst). The same 39.1M budget
  sufficed to reach a single deferred choice after 19,483,714 calls.
  Resuming filled it in 10,417 more calls.

The merge retained the first move for each conflicting proposal
(`PILOT_MERGE=first`, two conflicting occurrences in the second
run). Completion used `PILOT_DEFER_MISSING=1` and
`PILOT_RESET_DEPTH=14`, then `PILOT_RESUME_MOVES` on the unfinished
stream at depth 48. Changing both the slot budget and the table
cutoff prevents attributing the difference to either one alone.

## Independent replay

Run from the repository root with Bash, zstd and the Linux
[week binaries](../../../../../../build.sh).

```sh
d=bench/deterministic/week/alternatives/bc6/joint/retreat/kb4/kc4
bash "$d/replay.sh" "$WEEK_BIN" new-kc4
```

The replay uses the [parent history](../key), confirms the unique
captures, enumerates all seven choices and checks the full strategy
in two independent engines. The [result](checked.tsv) comprises
6,313,050 states and 3,902,807 Black choices with a maximum height
of 182 plies. The fully unfolded strategy would visit
85,248,988,909,541,064,999,186 nodes. No table files or candidate
plans are required.
