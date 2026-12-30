# Four White counterexamples under 21.f4

The [19.Kb4 route](../) still needs a Black strategy after 20.Ba6
bxa6 21.f4. The following two branches rule out specific responses.
No verdict is implied for 21.f4 itself.

```text
1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5 9.Kc3 Qc7 10.Na3 Qxh2
11.Rxh2 d5 12.Rxh7 Rxh7 13.cxd5 c4 14.Kxc4 Rh3
15.Nxh3 Bxh3 16.gxh3 Kd8 17.Nb1 Nh6 18.d6 exd6
19.Kb4 Kd7 20.Ba6 bxa6 21.f4 a5 22.Kxa5 g5 23.fxg5 Ng4 24.hxg4
```

## Three of eleven moves lose after 24...f6 25.gxf6

```text
5b2/3k4/3p1P2/K7/6P1/4P3/8/1N6 b - - 0 25
```

* **25...Ke6** loses after 26.e4 Kxf6 27.g5 Kxg5 28.e5 dxe5
  29.Na3 Bxa3 30.Kb4 Bxb4.
* **25...Ke7** loses after 26.fxe7 Bxe7 27.g5 Bxg5 28.Nd2 Bxe3
  29.Ka4 Bxd2 30.Kb4 Bxb4.
* **25...Bh6** loses to 26.g5. The strategy includes 162 states
  and covers all replies.

Black's replies in the first two lines are compulsory. White wins
by giving away every piece, including its king. The superficially
similar 25...Be7 26.fxe7 Kxe7 leaves a king instead of a bishop.
It is outside these wins. A Black safety proposal on that branch
ran out of a 113 million state budget. It has no verdict.

## One deeper alternative after 24...Bh6

After **24...Bh6 25.gxh6 f5 26.gxf5 Ke6**, White wins with
27.fxe6 d5 28.e4 dxe4. At this point White has a king, a knight
and two pawns against a pawn. Both checkers follow play to the end.
The 4,061-state strategy represents 6,098,166 visits in a tree.
Other moves instead of 26...Ke6 remain outside this result.

## Discovery and replay

The [native pilot](../../../../../../recovery/strike/ten-g3/pilot/)
searched from each of the eleven Black moves on move 25, with White
as target, positive sign, five-man exits, six-man pruning, profile 13,
scale 10 and 1,650,000 slots. The three winning strategies completed
with a 14 million call budget and reset depth 14. For the fourth line
the proposed seed was 28.e4 dxe4. The forced prefix was included
before both final replays. The [signed counts](checked.tsv) bind
each result to its entire opening history.

From the repository root on Linux, after installing the
[week build](../../../../../../build.sh) dependencies, run

```bash
week=bench/deterministic/week
d=$week/alternatives/bc6/joint/retreat/kb4/f4
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/audit"
```

The script checks the common forced captures and the eleven-move
denominator. Both independent DAG verifiers then replay all four
White wins without external table values. The remaining eight keys
on move 25 are listed in `$t/audit/other`.
