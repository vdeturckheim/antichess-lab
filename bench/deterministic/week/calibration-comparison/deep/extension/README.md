# How strongly should we favor White after 1.c4?

**A White win after 1...Nc6 looks plausible. The whole opening remains uncertain.** If we try to refute White's first move, start with **1...c6**. It is still the toughest of these four defenses in both search profiles. One winning Black reply would suffice. To prove White wins we would need a strategy against every reply.

The [remaining defenses and the forced capture after 1...b5](remaining/) complete the same comparison on all eight unconfirmed or tentative replies. Both profiles still prioritize 1...c6 among replies giving White a choice.

One concrete difference emerged [after 7...Nxa6](c6/). The immediate 8.b4 loses. Waiting until 8.Ra1 Nc7 9.b4 removes that refutation and gives White 17 checked wins among 22 Black replies. The five remaining replies include both 9...Rd8 and 9...Ne6 from our search. Even proving all five for White would still leave Black alternatives before 9.b4.

The [equal-budget follow-up](responses/) tested every legal White second move separately. It again favors 2.b4 against ...Nc6 and 2.Nc3 against ...c6. Its known wins and losses overlap in score.

## Increase the budget without changing the positions

We kept the same [12 positions](../roots) as in the [38.4 million slot comparison](../). All four Linux GB10s ran two low-priority CPU processes each. Each trial started empty, without endgame files or cached strategies. The 48 searches expanded **4,604,107,976** nodes and used **1,449.70 user CPU seconds** in total. The slowest process took 227.50 seconds. Peak RSS per process stayed at or below 2,055,680 KiB. **No root was solved.**

| After 1.c4 | Flat 38.4M | Flat 96M | Weighted 38.4M | Weighted 96M | White choice at 96M |
|---|---:|---:|---:|---:|---|
| c6 | 1.778 | 1.798 | 1.910 | 1.773 | 2.Nc3 |
| g6 | 1.880 | 1.918 | 2.047 | 1.906 | 2.a4 three times, 2.c5 once |
| c5 | 1.975 | 2.005 | 2.162 | 2.058 | 2.b4 |
| Nc6 | 3.244 | 3.209 | 3.811 | 3.574 | 2.b4 |

The [score](../../) averages log₂(disproof number / proof number) from White's perspective for both targets. Larger values make White more attractive to investigate. All four runs on a board use the same engine. They vary the target side and the weighting. They cannot serve as four independent predictions.

* In both profiles the four known Black wins scored below all three comparable White wins. At 96M the [flat gap](ranking.tsv) was 0.984 to 2.089 and the weighted gap was 1.173 to 2.099. **1...Nc6** is inside the White range. The other three are between groups. The [adjustment for reply count](normalized.tsv) moves 1...c5 slightly inside the weighted White range.
* All three comparable White controls start with 1.c4. The Black controls come from other openings. Some labels are [external](../../#labels-and-measurement). We have no draw controls. The known White win after 1.e3 b5 scores below zero in both profiles and has only one legal move. Even consistent rankings do not establish a win probability.

## Cold starts further down the line

We restarted at the most frequently selected ten-ply continuation per defense. The [raw paths](paths.tsv) agreed across all four settings except for 1...g6. The [restart trials](restarts.tsv) added 16 runs. No complete certificate emerged. Sizes and legal options differ, so the following scores cannot be compared directly with the root table.

* **1...c6** led to 2.Nc3 b5 3.Nxb5 cxb5 4.cxb5 Qa5 5.Rb1 Qxd2 6.Kxd2 Ba6. The replay then enforces both compulsory captures **7.bxa6 Nxa6**. All four fresh searches chose **8.Ra1 Nc7 9.b4**. Black's choice on move nine splits between ...Rd8 and ...Ne6. This agreement at 96M is sensitive to the start position. The previous [restart at 2...b5](../) chose different Black fourth moves.
* **1...Nc6** again reached 6...Rxb2 in the queen sacrifice. All four fresh searches picked **7.d3**, giving a reason to keep the [alternative](../../../alternatives/bc6/d3/) alongside the [7.e3 proof attempt](../../../alternatives/bc6/bridge/).
* **1...c5** led to 2.b4 cxb4 3.Ba3 bxa3 4.Nxa3 b5 5.cxb5 Ba6 6.bxa6 Nxa6. All four restarts chose **7.Qc1**.
* **1...g6** had no unanimous continuation. We tested the only path selected twice. Both Black-target restarts at this position flagged an excluded root. Their zero proof numbers carry no outcome. We report both paired scores as unavailable.

## Reproduce

Requires a Linux [week build](../../../) with `check`, `expand` and `jobs`. From the repository root, check the archived arithmetic and move legality with

```bash
p=bench/deterministic/week/calibration-comparison/deep/extension
t=$(mktemp -d)
bash "$p/audit.sh" "$week_bin" "$t/audit"
bash "$p/check-restarts.sh" "$week_bin" "$t/policies"
```

Run one rank per worker, or repeat all searches sequentially. Use absolute paths when passing the collected directories to the audit scripts.

```bash
mkdir "$t/initial" "$t/restarted"
for i in 0 1 2 3; do
  nice -n18 bash "$p/trial.sh" "$week_bin" "$i" "$t/initial/$i"
  nice -n18 bash "$p/restart.sh" "$week_bin" "$t/initial/$i" "$i" "$t/restarted/$i"
done
bash "$p/audit.sh" "$week_bin" "$t/fresh" "$t/initial"
bash "$p/check-restarts.sh" "$week_bin" "$t/fresh-policies" "$t/restarted"
```

[Raw records](raw.tsv) follow the [original schema](../../). The [initial](times) and [restart](restarts.time) timings contain rank, target, wall seconds, user seconds and peak KiB. The [restart positions](starts), [scores](policies.tsv) and [selected paths](continuations.tsv) are separate from the first 48 runs. Both scripts check deterministic fields and compare selected paths. Timings vary with other jobs.
