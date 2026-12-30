# Does the move ranking survive six times the search budget?

[The follow-up at 96 million slots](extension/) retests the same 12 positions and restarts the search after the most common continuation of each candidate.

All four candidate positions kept their order in both profiles. **Investigate 2.b4 after 1.c4 Nc6 for White and test 1...c6 first for Black.** Among these four, ...Nc6 still resembles the known White wins most closely. The other three score between the control groups. This ordering does not establish a winner, or distinguish a win from a draw.

| After 1.c4 | Flat 6.4M | Flat 38.4M | Weighted 6.4M | Weighted 38.4M | Common start across all four deeper trials |
|---|---:|---:|---:|---:|---|
| c6 | 1.747 | 1.778 | 1.842 | 1.910 | 2.Nc3 b5 3.Nxb5 cxb5 4.cxb5 |
| g6 | 1.870 | 1.880 | 2.002 | 2.047 | 2.c5 b6 3.cxb6 cxb6 |
| c5 | 2.001 | 1.975 | 2.114 | 2.162 | 2.b4 cxb4 3.Ba3 bxa3 4.Nxa3 |
| Nc6 | 3.323 | 3.244 | 3.786 | 3.811 | 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 |

The [score](../) is an average of two log2(DN / PN) values from White's perspective. Larger values favor investigating White. We repeated each profile once per target color with fresh caches and 38.4 million slots. Both profiles use the same rules and search core. Their agreement is a sensitivity check, with no statistical independence implied.

## Where the lines diverge

* After 1...c6 and the five plies shown, flat selects 4...Qc7 and weighted chooses 4...Qa5. They share a forcing start and disagree about Black's next move.
* After 1...g6 and the pawn exchanges, the two profiles select 4.b4 and 4.g3. The replay checks that ...b5 instead of ...b6 makes en passant compulsory and leads to exactly the same FEN after ...cxb6.
* After 1...c5, every deeper run continues with 4...b5 5.cxb5 Ba6 6.bxa6 Nxa6.
* After 1...Nc6, all four runs continue with 4...Rxa7 5.Rxa2 Rxa2 6.Bb2 Rxb2. The [prior queen sacrifice study](../../alternatives/bc6/) has winning White certificates for several branches along this route. We supplied none to the searches.

Each continuation follows the selector through a partially expanded search tree. A chosen move can be wrong. The path audit checks legality, and no numerical value is treated as a game result.

## Controls and limitations

We used the same [public labels](../README.md#labels-and-measurement) and selected four Black wins and three White wins with 19–22 legal replies. We chose the White controls to challenge the prior separation, including the two weakest at the smallest flat budget. The closest controls at 6.4M were 1.f3 d5 and 1.c4 Nh6. At 38.4M the former scored 1.302 flat and 1.585 weighted. The latter scored 2.203 flat and 2.325 weighted.

The [rank comparison](ranking.tsv) puts each of the three White controls above every Black control in both profiles at 38.4M. A [reply-count adjustment](normalized.tsv) adds log2(22 / legal replies) to the rounded scores and gives the same ordering between classes at this budget. At 6.4M it had reversed one weighted pair. All three White controls share 1.c4 and the four Black controls start with other moves. Twelve pair comparisons still use only seven boards. We have no draw controls here and cannot turn these rankings into win probabilities.

The forced control 1.e3 b5 illustrates the danger. White has a winning strategy, yet the score is −0.688 flat and −0.849 weighted. It is higher than at 6.4M and still below the entire quiet White range.

## Cold searches inside the chosen lines

The [follow-up list](follow) freezes the flat, White-target selector for one move by each side after all four candidate roots, the two boundary controls and 1.e3 b5. We added two deeper positions after seeing their paths, the ten-ply queen sacrifice continuation after ...Nc6 and the pawn exchange after ...g6. Each new position received an independent 32M-slot budget per profile per target, with the entire legal prefix supplied again. These conditioned lines are outside the control comparisons. Selecting one reply changes the obligations even if the search gets no more accurate.

* After 2.b4 Nxb4 all four restarts select 3.Qa4 again. Starting from 6...Rxb2, all four follow **7.d3 Rxe2 8.Nxe2 b5 9.cxb5 Ba6 10.bxa6 d5 11.Nc1 Kd7**. That gives a specific alternative to the prior 7.e3 and 7.c5 plans.
* After 1...c6 2.Nc3 b5, all four cold searches still select 3.Nxb5 cxb5 4.cxb5. The choice on move four changes to ...a6, ...Na6 or ...a5. Both pawn moves reach the same FEN after 5.bxa6. The difference between the original and restarted searches makes the specific Black queen move on move four a poor assumption to build into a solver.
* After 1...c5 2.b4 cxb4, the first eight plies of the new strategy agree with the original line, starting with 3.Ba3.

None of the 84 trials delivered a complete root certificate. Even the known White win 1.e3 b5 changed from negative to positive after 2.Bxb5 Nh6, which leaves one legal White move again. This is another reason to avoid reading a winner from the sign.

## Verification and repetition

[Scores](scores.tsv) compare the prior and deeper columns. Dashes mark positions with no earlier comparison. The [raw trials](raw.tsv) use the same fields as the [earlier study](../). The [continuations](paths.tsv) list the root, cap, profile, target, then up to ten move/PN/DN/pending records. [Process times](times) list group, target, wall seconds, user seconds and peak resident KiB. Each group used two low-priority CPU threads concurrently on a shared GB10.

To check the recorded arithmetic, move sequences and en passant transpositions from a Linux checkout, run the first replay. The optional last line repeats the CPU searches and compares all deterministic fields and selected continuations. The parent replay checks the locally archived reference labels separately.

```bash
week=bench/deterministic/week
p=$week/calibration-comparison/deep
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$p/replay.sh" "$t/bin" "$t/replay"
nice -n 17 bash "$p/replay.sh" "$t/bin" "$t/repeat" search
```
