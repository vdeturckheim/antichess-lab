# Proving 1.c4 in antichess

**Open.** This is a map of the proof obligations and the evidence we can replay. Every count below is local to a position. Adding the counts or interpreting them as a percentage of the search completed would be misleading.

| Question | Evidence | What remains |
|---|---|---|
| Can White win after 1.c4? | [Four winning strategies](../bench/c4root/plus/) against b6, d6, e5 and f5. [Smaller f5 proof](../bench/c4root/later/). | Win against each of 16 remaining first replies. |
| Can Black win by 1...Nc6? | [15 of 22 White second moves lose](../bench/deterministic/week/alternatives/). The checked strategies cover 683,351 nodes. | b4, c5, d4, g4, Qa4, Qb3 and Qc2. |
| Can Black win by 1...b5 2.cxb5 d6? | The capture is forced. [13 of 22 White moves lose](../bench/deterministic/week/final/a3/), including 3.a3 Bh3 and [3.f3 Bg4](../bench/c4root/f3.json.gz). | Na3, Qc2, Qa4, a4, b3, b4, f4, g4 and b6. [White wins against 102 of 192 replies across these nine moves](../bench/deterministic/week/#what-would-count-as-a-solution). A White win against every reply to any one of those White moves would rule out this defense. |
| How does 3.b6 cxb6 4.g4 Bxg4 5.f3 Bxf3 6.Nxf3 g5 7.Nxg5 stand? | [13 White wins](../bench/deterministic/week/bishop/lab/) and [two more non-losses](../bench/deterministic/week/bishop/lab/rook/). The same rook recapture covers both 7...Qc7 and 7...Qc8. | Six Black replies need a result here. A White win still requires stronger evidence against both queen moves and all earlier alternatives. |
| Does 3.Qc2 Bb7 work for Black? | In the 7.exf3 line, [10.g4 loses](../bench/deterministic/experiments/planner/bridge/). After 8...Qc8, Black has answers to 26 of 28 White moves. | 9.Ba6 and 9.Rh6 can reach a shared [11.b3 obstacle](../bench/deterministic/experiments/planner/rd8/). Other lines under 3.Qc2 also remain open. |
| Is 3.Qa4 Nf6 a way through? | [White wins with 4.Qxa7 Rxa7 5.b6](../bench/c4root/later/). | Black can choose another third move. |
| What about 2...e6? | [5.Qc2](../bench/swiss/) is a key test of 3.Nc3 d5 4.Nxd5 Qxd5. | The [5...Qxa2 proof](qxa2/) closes one more of the four captures. Investigate 5...Qxb5 and 5...Qxd2. |
| What narrows the line after 5...Qxd2? | [29 exclusions after 14...Kxc6](q29/), seven relying on table probes. | Test 15.g3, the only remaining White candidate at that node. |
| How close is 12.e3 after 11...g5? | [20 Black replies covered and one partial strategy](reduce4/). | Four move-19 positions remain under 12...Kd8. |
| Can White win after 11...g5? | **Yes, with [12.e4](e4win/)**. All 21 replies are covered, including 12...f6. Four depend on strict White wins in the public tables. | Check other Black choices after 11.bxa6. The alternative 12.e3 is no longer needed here. |
| Does 11...g6 hold? | **No. [12.e4 covers all 20 replies](g6/)** under the table assumptions. The alternative 12.e3 also has a [shortcut](shortcuts/) if Black replies ...g5. | Only 11...Kd8 remains after 11.bxa6 (19 of 20 covered). |
| Does 12.a7 work after 11...f5? | **[All 19 replies covered](f5/)**, including 12...f4 13.a8=K. | Two continuations depend on table lookups. |
| What about 11...Kd8? | [12.e4 Nc5](kd8/e4/) lets Black avoid losing under the table assumptions. [12.Kc2 g5](kd8/kc2/) wins for Black. | [12.Kd1 Kc7 13.Bg5](kd8/kc7/) brings the campaign to 20/22 under the table assumptions. Resolve ...Nc5 and ...g5. |

## What the evidence suggests

There is no reliable favorite for 1.c4 as a whole. The [larger search comparison](../bench/deterministic/week/calibration-comparison/deep/extension/) favors White after **1...Nc6 2.b4**. Among the unconfirmed initial replies that leave White a choice, **1...c6** is the most promising place to look for a Black refutation. The scores overlap across known outcomes in deeper tests, and the experiment has no draw controls. Counting bad White moves is also unreliable. In the [1.e3 Nc6 control](../bench/deterministic/week/alternatives/control/) White has a forced win even though 21 of 30 choices lose.

For 1...Nc6 2.b4, one [candidate route](../bench/deterministic/week/alternatives/bc6/bridge/) needs wins against 8...b5 and 8...c5. Both can reach a promotion on b8 in a particular continuation. After 25.axb8=K the [verified strategy against 25...h5](../bench/deterministic/week/alternatives/bc6/overlap/ne7/king/h5/assemble/) covers 38,317,136 states. It leaves [ten other Black defenses](../bench/deterministic/week/alternatives/bc6/overlap/ne7/king/h5/kg6/rh7/remaining) at that promotion alone. Earlier alternatives on both routes also need coverage.

## A refuted Black plan under 3.a4

After 1.c4 b5 2.cxb5 d6 3.a4 Nc6, the [forced route through 9.Rxh2](../bench/deterministic/week/armsprint/nh6/) makes 9...g5 an important test. In one continuation after 10.Bh3, White beats **15...Rd8** with **16.Kd1**. The [11,355,961-state strategy](../bench/deterministic/week/armsprint/g5/rd8/) passes replay after either 14.Ke1 or 14.Ke3. Its last missing branch was [19.Rxb1 Kf6 20.e4](../bench/deterministic/week/armsprint/g5/kf6/). Black has thirteen legal choices after 15.Kxd2. This excludes one plan and leaves 9...g5 open.

## A separate test after 2...Na6

After 1.c4 b5 2.cxb5 Na6 3.bxa6 Bxa6 4.e3 Bxf1 5.Kxf1 e6 6.b4 Bxb4, Black wins against 7.Na3, 7.Bb2, 7.Ba3, 7.d4 and 7.e4. The [game study and replay files](../book/long/) leave the other 23 seventh moves unclassified. The [annotated game](../book/long/c4.md) includes both recaptures after 7.Ba3 Bxd2. This changes no first-reply counts.

## White wins after 5...Qxa2

[The composite proof](qxa2/) checks all 28 legal Black replies to 6.Rxa2, assuming the public giveaway tables. After 6...Bc5 the main strategy uses 7.Qxh7. The key decision on move 15 is to advance the e-pawn. The rook offer studied below loses.

## Why the a-pawn matters

Follow the proposed line below. The branches are research choices unless explicitly identified as compulsory.

```text
1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxa2 6.Rxa2 Bc5
7.Qxh7 Bxf2 8.Qxg7 Bxe1 9.Qxh8 Bxd2 10.Qxg8 Bxc1 11.Qxe8 Bxb2
12.Rxb2 a5 13.Qxe6 fxe6 14.e4 a4 15.Rb3 axb3
```

After 12.Rxb2, [12 of the 13 Black replies](a6/) have replayable White wins. The [13.Qxe6 strategy](fourteen/) and [move-15 continuations](fifteen/white/) cover 12...a5 with tables. In particular, the 12...a6 strategy covers 104,528 distinct states and finishes within 126 plies.

Here a White win requires **16.b6 cxb6 17.Ba6**. The [23 exclusion proofs](../bench/c4root/bridge/) defeat every White deviation on moves 16 and 17. Black has exactly three legal captures on a6. A White strategy must cover all three. A single Black win there would defeat this particular White plan after 15...axb3.

[At move 15](fifteen/), nine of 20 choices lose by terminal replay. [15.Rb3](rc1/) and [15.Re2](fifteen/re2/) lose under the public giveaway tables. [Six choices win](fifteen/white/) under the same assumptions. Three remain unclassified.

## Reproduce

From the repository root on a system with Bash, a C++23 compiler, gzip and tar, run the following.

```sh
bash proving-c4/verify.sh
```

The [paper](../papers/c4.md) explains the search budgets, negative results and prior work. The [experiment log](../bench/c4root/) contains the underlying measurements. A timeout never establishes a draw. A refutation deep in this tree does not settle 1.c4.

[After 17.Ba6](captures/), the bishop capture loses to a forced stalemate. The rook and knight captures remain under investigation.

After [17...Nxa6](nxa6/), seven White moves lose. White must try 18.Ne2, and after 18...b2 only 19.Rc1 remains.

The [transposition table experiment](mixed-tt/) tests whether changing the index helps recover proofs with moving White pawns.

The [10...Ba6 investigation](../bench/knight/BA6.md) covers a different branch after 5...Qxd2. It led to [a stalemate exclusion for opposite-colored bishops](../bench/knight/OPPOSITE.md).

[Minimum stalemate material](geometry/) extends the opposite-bishop bound through 16 White units in the unrestricted placement model.

The [two-sided 2...d6 experiment](priority/) ruled out 110 individual Black replies. The [a3 transposition](../bench/deterministic/week/shortcut/) adds two more. A [partial strategy against 3...axb6](../bench/deterministic/week/b6/) has one deep gap. After 3.a4 White wins against 22 of 27 replies. Against 3...Nc6 the [forced route](../bench/deterministic/week/armsprint/nh6/) reaches 9.Rxh2. The [study of 15.Nb5](../bench/deterministic/week/armsprint/bh3/nb5/) follows one defense at that point.

[26.Ke4 is uniquely winning](../bench/knight/ke4/) on the 11...g5 branch. The proof joins a verified king sacrifice to ordinary counterproofs and two geometric exclusions.

[19.Rc1](rc1/) collapses the five promotions into one position. After 20...Bd7, eight of nine White replies lose. The table-assisted proof closes 21.Ne2 as well.

[19.Ra1](nxa6/rook/) loses to 19...bxa1=N. The final proof replaces both leaves of the [earlier tablebase reduction](nxa6/rook/ra1/) with explicit strategies. Replay covers 1,359,661 states. Across the two knight moves, 31 of 32 replies to ...b2 now lose.

[Two king promotions](king/) on the 5...Qxd2 branch have fully independent Black proofs. The larger strategy needed a graph minimization pass to fit the verifier's counter.

[The 15...e4 proof](../bench/knight/third/) on the 5...Qxd2 line covers every Black response to 16.Rc2, including all 16 replies after 16...Nc5 17.Rxc5. The archive includes 7,634 path certificates. Some are nested within others.

[The 24.h5 search](rc1/h5/) excludes nine Black replies by explicit wins and another six using tablebase bounds.

[23.Nh1 loses to 23...Bb5](rc1/nh1/) after 22.Ng3 Rf8. All four six-piece endgames now replay without tables. Both pawn moves admit Black non-loss strategies under the public tables.

[23.e5 loses](rc1/e5/ba4/) to 23...Ba4 under the public tables. The two lines 23.e5 Ba4 24.h4 Rd8 and 23.h4 Ba4 24.e5 Rd8 converge.

**15.Rb3 loses to 15...axb3**, conditional on the giveaway tables. [The direct replay](rc1/direct/) combines all earlier exclusions with the draw after 20...e5. [The winning strategy](rc1/) uses 20...Bd7. After [23.h4](rc1/h4/), 14 of 25 Black replies lose outright, ten draw under the tables and **23...Ba4 is the only Black win** under those assumptions.
