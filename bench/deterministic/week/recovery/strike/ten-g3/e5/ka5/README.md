# 19...Ng6 loses to 20.e4

After **19.g5**, [14 of the 26 Black moves](g5-replies/) lose in this archive. In particular, [20.e4 beats 19...Ng6](e4/) against every Black reply. The other twelve moves still need classification. The figures below describe earlier experiments.

The [21.Bxd2 certificate](bishop/) covers all 18 Black moves after the rook sacrifice on move 20. The other two difficult moves, [20...h5 and 20...h6](h-first/), both lose after adding the [return of the bishop to d2](h-first-rd2/).

After [15.e3](../), the line **15...Ka5 16.Kc3 Ne7** still has seven White moves without a Black certificate. One is 17.g4. A search that first chose 19...Ra8 left three king moves. Trying the other legal replies to 19.g5 found a smaller set of obligations.

| Black plan | Verified Black wins among White replies | Missing |
|---|---:|---|
| 17.g4 Kb4 | 1/2 | 18.Kxb4 |
| 18.Kxb4 Rhd8 | 23/24 | 19.g5 |
| 19.g5 Ng6 | 22/23 | 20.e4 |
| 20.e4 Rd2 | 1/2 | 21.Bxd2 |

After 20...Rd2 antichess requires White to capture the rook. The rook on a2 and the bishop on c1 can both do so. **21.Rxd2 loses.** The [manifest](manifest) holds all 47 sibling wins along this route. The bishop capture defeats this particular Black strategy for 17.g4. Other defenses remain possible.

Black faces this position after 21.Bxd2.

```text
2r5/p1p3pp/6n1/4p1P1/1KP1P3/P7/R2B1P1P/6NR b - - 0 21
```

The exact opening history in [root](root) followed by `g3g4a5b4c3b4h8d8g4g5e7g6e3e4d8d2c1d2` reaches it. **21...Nf4** forces **22.Bxf4 exf4**, which leaves White 21 legal moves. White wins with [23.Kc5](nf4-study/). Against **21...Ne7** the solution is [22.g6](knight-ends/). The [earlier h-pawn](next/) and [21...Nh8](nh8/) proofs cover three more moves.

## Other choices on move 17

These counts are local to one possible Black response. A missing move is a search target, with no assigned outcome.

| Choice | Black wins verified | White moves outside the proofs |
|---|---:|---|
| 17.Rb2 Kb5 | 1/2 | 18.cxb5 |
| 17.Rc2 Kb4 | 1/2 | 18.axb4 |
| 17.Kb3 Ka4 | 0/1 | 18.Kxa4 |
| 17.c5 Rcd8 | 24/26 | 18.Rd2 and 18.c6 |
| 17.Ne2 Rb8 | 27/28 | 18.Rb2 |
| 17.h3 Rb8 | 22/24 | 18.Rb2 and 18.Re2 |

## What the archive proves

Across 17 selected positions the two independent checkers agree on **239 Black wins among 264 legal continuations**. These include several nested sets and competing plans. Adding them gives a count of certificates only. The strategies contain 11,740 Black decisions and 26,656 states summed over the individual graphs, expanding to 45,057 tree nodes. The deepest continuation is 36 plies.

The same 239 streams also replay from **15...Ne7 16.Kc3 Ka5**. A further 163 replay in the line **15...Ka5 16.Kc3 Kb4 17.Kxb4 Ne7 18.g4 Rhd8**. The move order determines which positions have already occurred, so the two verifiers replay the complete histories each time. These repeated checks give no additional distinct wins.

The [counterplay file](counters.tsv) adds 34 White certificates covering 21 of 24 Black replies after 20.e4 and 13 of 18 after 20...Rd2 21.Bxd2. For example, 20...Rd5 loses in a 24,291-node White strategy. The file has no sign for an unproved reply.

## Method and replay

Native CPU depth-first proof-number search reused positions from prior certificates. One pool suggested continuations for the target side. A second identified replies with known counterplay. The search kept complete siblings at unresolved nodes, then ran separate searches from the remaining full histories. Candidate strategies were combined by position with a preference for exits to less material. Only complete legal move streams survived both external replays. No tablebase verdict is needed at replay time.

For the pivotal comparison, a [sweep](search.tsv) of 25 alternatives to 19...Ra8 used profile 16, scale 4 and 4.9 million slots per trial. At 19...Ng6 the solver expanded 4,672,188 nodes. At 20.e4 Rd2 21.Bxd2, a separate profile 14, scale 4 trial expanded 64,875,854 nodes without settling that position. These are exploratory search counts. They exclude replay and hardware comparisons.

From a Linux checkout with the [week tools](../../../../../build.sh) and Zstandard, run

```sh
p=bench/deterministic/week/recovery/strike/ten-g3/e5/ka5
bash "$p/replay.sh" build/cluster-bin
```

The replay regenerates every legal reply at each suffix in [routes](routes). A zero in [manifest](manifest) marks an omitted proof. Each one corresponds to a stream in [proofs.zst](proofs.zst). The two checkers must reproduce [sign.tsv](sign.tsv), including the counts used to unpack the archive. The White trees in [counters.zst](counters.zst) are independently replayed under both initial move orders.
