# The rook sacrifice on h6

Follow the [9...Bh3 line](../) to 11.Rh6. Black must play **11...gxh6** and the strategy under study continues **12.Bh3 Qxh3 13.Nxh3**. Both queen capture and knight recapture are compulsory. [The full history](base) ends with Black to move.

| Black's 13th move | Checked result |
|---|---|
| e6 | **White wins with 14.e4.** The complete graph has 6,085,442 states, 3,784,644 White choices and a longest line of 192 plies. |
| h5 | 14.Kf3 beats 14 of 15 Black replies. Only 14...h4 is open here. |
| Rc8 | Black wins against 12 of the 21 replies. For the [other nine](gaps), the common continuation 14...Kd7 15.cxd7 a6 loses in all nine cases. |

The [earlier seven unresolved choices](../nxh3/open) therefore lose one member, 13...e6. Neither 13.Nxh3 nor 11.Rh6 is settled by this experiment. This line belongs to the 3.a4 branch of 1.c4 b5 2.cxb5 d6.

## A win that needed a repair

The e6 search broke the position into four gaps after 14.e4. A second round left seven paths. Three reached the same board with a white bishop on e8 and king on f4. A fourth reached the same continuation one capture later. All seven yielded short proposals for reaching endgame tables. We kept the complete histories.

The first assembly reached 6,081,259 states in 19,820,104 guide steps, with 26 missing decisions. Raising the reset search depth from 14 to 45 filled them. The array verifier then rejected the candidate for a quiet draw hazard. The [repair tool](../../../recovery/strike/ten-g3/pilot/REPAIR.md) examined 36 flagged positions and changed **one decision**. Both verifiers then accepted the full strategy. No table result is used during replay.

A sample ending from the plan is 14...e5 15.d4 exd4 16.Bxh6 Bxh6 17.e5 dxe5 18.Nd2 Bxd2 19.b4 Bxb4 20.Nf4 exf4 21.Kg3 fxg3 22.Re1 Bxe1 23.a5 Bxa5. White's last pawn on c6 is blocked by c7 with no capture available. White wins by stalemate in antichess.

## One promotion defeats a shared defense

After 13...Rc8, take one of the nine moves below and then **14...Kd7 15.cxd7 a6**. The resulting five promotions are every legal White choice. Each row has a complete White proof beginning **16.dxc8=N**.

| White 14th move | Other promotions proved to lose | Still unclassified |
|---|---|---|
| Ra3 | B, Q, R | K |
| Na3 | K, Q, R | B |
| e3, Ke1, Kf1, Kf3, Kg1, Kg2, Ng1 | B, K, Q, R | None |

This rules out 15...a6 for this approach on all nine branches. Black can still change either move. We also checked nine choices of Black's 15th move per branch, 405 promotion positions including the a6 cases. The Black screen proved 238 of them, leaving one unclassified promotion in 32 of the 81 groups before the White follow-up. For the five promotion types the Black counts were 19 bishops, 33 knights, 51 kings, 63 queens and 72 rooks. This is a selected sample of positions, not a general promotion ranking.

In the Kf3 case the same board occurs after each of these sequences starting just after 13.Nxh3.

- 13...Rc8 14.Kf3 Kd7 15.cxd7 a6
- 13...a6 14.Kf3 Kd7 15.cxd7 Rc8
- 13...Kd7 14.cxd7 a6 15.Kf3 Rc8

The halfmove clocks are 0, 1 and 2. Both checkers replayed the five results on each full history. The knight is the only winning promotion in each case.

### How much can two separate proofs share?

The [11.Raa3 continuation](../king/) also permits 14.Na3 Kd7 15.cxd7 a6 16.dxc8=N. The boards differ. On that line White still has the bishop on f1 and knight on g1. On the h6 line White retains the rook on a1 and has a knight on h3.

After the promotion the two verified strategies contain 4,211,243 and 3,735,462 states. Their [intersection](knight/overlap.tsv) contains **2,551,715** exact board, turn and en passant identities. Only three shared positions have more than four pieces. The policies agree on 1,611,838 of 1,611,841 shared White decisions. The three conflicts and the different paths into these states mean that any combined strategy still needs fresh cycle, quiet clock and history checks.

## Offline replay

From the repository root on Linux with Bash, a C++23 compiler, SQLite and zstd, run

```bash
week=bench/deterministic/week
d=$week/armsprint/bh3/rh6
t=$(mktemp -d)
bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white" "$t/main"
REPLAY_JOBS=4 bash "$d/knight/replay.sh" "$t/bin" "$t/white" "$t/promotions"
```

The first script checks e6, h5 and the 12 direct Black wins after Rc8. The second checks all 238 Black subproofs, the nine White knight promotions and the three Kf3 histories. Set REPLAY_JOBS to 1 to reduce memory use. [Main](replay.time) and [promotion](knight/replay.time) replay times exclude compilation of the weekly tools. The optional comparison uses the companion archived strategy. Run it only after verifying that archive as well.

```bash
bash "$d/knight/overlap.sh" "$t/overlap"
cmp "$d/knight/overlap.tsv" "$t/overlap/counts"
```

## Search records

[White](white.tsv), [Black](rc8.tsv), [promotion](probes.tsv) and [knight](knight/pilot.tsv) probes record history, piece cutoff, slots, profile, scale, height, the word total, proof and disproof numbers, expansions, slots used, subplans, gaps, wall and CPU seconds, peak KiB and exit code. White and knight rows start with a run ID. Use the [White frontier](../../../routes/shallow/bishop/knight/build.sh) or [Black version](../../f4/qd5/frontier-build.sh) with the first six parameters followed by an output gap file. Table availability affects the search.

For [completion](completion.tsv), use the [pilot tools](../../../recovery/strike/ten-g3/pilot/) and local WDL and DTZ files. The recorded candidate plans are [e6](e6plan.zst), [h5](h5plan.zst) and [a6 after Kd7](knight/plans.zst). Filter the latter two by full starting prefix. Each attempt uses the full key, extracted plan, step budget and new output directory. Use PILOT_SIDE=white, PILOT_SIGN=1, PILOT_PRUNE=6, WDL_PIECES=6, PILOT_PATH_LIMIT=511, PILOT_DEFER_MISSING=1, PILOT_MERGE=first and PILOT_RESET_DEPTH=14. The e6 completion used 88M steps as the cap, then PILOT_RESUME_MOVES pointing at unfinished with depth 45 and a 36M cap. To repair, remove PILOT_MERGE, set PILOT_RESUME_MOVES to the second stream, PILOT_GRAFT=99 and depth 20. Supply just the starting key as the one-line plan with a 61M cap. The h5 and knight caps were 49M and 36.2M to 45M. Completion time groups are wall seconds, CPU seconds, peak KiB and exit code. Solver statistics give steps, table plans, states, decisions and internal microseconds. [Black completion](rc8-completion.tsv) lists solver statistics before the timing groups. [Promotion completion](promote-time.tsv) lists them after the first timing group. A second timing group, where present, measures array verification only.
