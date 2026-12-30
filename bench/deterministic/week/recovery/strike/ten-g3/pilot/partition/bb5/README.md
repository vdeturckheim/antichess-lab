# Black refutes 16.Bb5 after 15...Rh5

In the [same line as 16.Nc3](../nc3/), **16.Bb5 Rxb5** wins for Black. The [verified strategy](result.tsv) contains 1,035,260 states, 564,137 Black choices and at most 124 further plies.

```text
1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5 9.Kc3 Qc7 10.Kb4 Qxh2
11.Rxh2 cxb4 12.Rxh7 Rxh7 13.c5 b6 14.cxb6 Ba6 15.Bxa6 Rh5
```

The [inventory audit](audit.sh) generates all 19 White moves in this position. It verifies the 16.Bb5 and 16.Nc3 strategies and [15 smaller wins](siblings.tsv) found by the CUDA scout. The **two moves outside this set are 16.Na3 and 16.Nh3**. Even a win against both would settle this particular 15...Rh5 decision. White has other choices higher up.

## The two jobs that resisted direct completion

A [28,527-line proposal](bishop.zst) gave [251 obligations](bjobs) with a 780-line limit. The first profile solved 234, the second another 15. The third could not finish the last two. The four initial worker runs took 198.68, 60.50, 144.24 and 142.69 seconds including local checks. The slowest worker peaked at 1,380,800 KiB RSS. The timings exclude the proposal, transfer and assembly. Equal path counts gave very unequal workloads.

1. **Job 58** failed to finish a four-piece plan. Reducing the limit to 100 lines created eight searches that all passed with the first profile on one worker in 4.72 s. The result has 67,348 states.
2. **Job 216** had only one path in the proposal. It stopped at a transposition. The same board arose after either **17.Nd2 Rxb6 18.Ne2** or **17.Ne2 Rxb6 18.Nd2**. We assembled 63 previously proved descendants of the former and verified all 489,454 states again on the latter history. The [checks](children.tsv) record the first repair and both move orders for the second.

## Replay

Use the [parent build instructions](../#reproduce-on-linux). The full audit includes the 16.Bb5 replay. No CUDA device or tables are needed. It [took 61.05 s](audit.time) on a shared Linux worker. The standalone [16.Bb5 replay](replay.time) took 44.55 s.

```bash
bash "$d/bb5/audit.sh" "$t/tools" "$t/bb5-audit"
```

For fresh discovery use the [worker](../work.sh) with side `black`, input `bjobs`, ranks 0 through 3 and the following settings. Repeat on `b58single` with rank 0 and only the first two profiles. The compact siblings were collected from the CUDA scout with the counter128 policy and budgets 210000, 980000 and 4120000. Their engine scores play no part in replay.

```bash
export PROFILES='3.13.6.8700000.5 3.14.5.22800000.5 4.14.6.11200000.5'
export STEPS=10200000
bash "$d/work.sh" "$t/pilot" black "$d/bb5/bjobs" "$rank" "$t/bb5-$rank"
```
