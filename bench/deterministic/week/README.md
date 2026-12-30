# A four-worker test of 1.c4

**1.c4 remains unresolved.** The experiment gives one Black defense a hard budget of 167 elapsed hours across four GB10 machines running concurrently. The clock starts with the research request, including setup. It runs from December 30, 2026 at 00:10:28 UTC to January 5, 2027 at 23:10:28 UTC. This is an experimental limit. There is no measured sub-week solution time.

**Opening checkpoint.** The [3.a3 Bh3 certificate](final/a3/) brings the 1...b5 2.cxb5 d6 defense to **13 of 22**. [Nine White choices](#what-would-count-as-a-solution) remain. White still has [four of twenty](../../c4root/) checked answers at move one.

## What changed at the latest checkpoint

* [Black beats 13 of 16 White moves after 13...Kb5](routes/shallow/kb5/), including 14.g4 Ne7. The three remaining moves here are 14.d3, 14.f3 and 14.g3. This line sits under 7...Kd7 8.Na3 Kc6 9.Nb5.

* [8.d4 defeats 7...f6](routes/shallow/f6/) under both capture orders. This brings White to 15 of 18 after 7.axb3, leaving 7...c5, ...Kd7 and ...Kd8. The first-move count is unchanged.

* [8.Nf3 defeats 7...Rc8 and 7...h6](routes/shallow/rc8/complete/) under both capture orders. White now beats 14 of 18 replies after 7.axb3. This does not change the four verified wins at move one.

* [Two remaining replies in the 7...Rc8 strategy](routes/shallow/rc8/) after verifying 17...Rf7 18.exf7 under both capture orders. The new merger assembled a complete 10.65-million-state benchmark about four times faster and preserved every output byte.

* [White beats twelve of eighteen choices after 7.axb3](routes/shallow/a6/). In the 7...Kd7 line, 8.Na3 Kc8 loses to 9.Nb5. Against 8...Kc6 three White replies remain open.

* [Six fewer gaps after 3.Qa4](routes/shallow/six/) across two Black defenses. One 8.b4 Kc8 proof works under both capture orders. The 3...Ba6 plan has six gaps left.

* [15...Kd7 and the forced king promotion](armsprint/g5/kd7/) covers six of sixteen replies after 16.cxd7. Both histories passed replay. The defense remains open.

* [16.Kd1 wins against 15...Rd8](armsprint/g5/rd8/) after 12...Rc8 and either king move on turn 14. The assembled proof covers 11,355,961 states. White closed the [last two replies to 19.Rxb1](armsprint/g5/ten/) with [20.Rd1 against ...Kf8](armsprint/g5/kf8/) and [20.e4 against ...Kf6](armsprint/g5/kf6/). An [endgame experiment](armsprint/g5/exits/) records how revisiting promotions helped on the alternative 20.Rd1 route. The opening remains undecided.

* In the [19.Rxb1 line](armsprint/g5/rxb1/), White beats [19...a6](armsprint/g5/a6/) and [19...Ke8](armsprint/g5/ke8/) with 20.Rd1. These two proofs bring the 14.Ke3 history to nine of eleven. A strategy on the first line replayed in a different move order at quiet clocks two and zero. Reusing the ...a6 moves accelerated the ...Ke8 completion from 66.04 to 17.62 seconds in one paired CPU trial.

* After 16.Nxd2 g5, the two remaining sacrifices lead to [a verified Black non-loss against 18.Kg3](armsprint/nh6/today/h4more/) and [one gap against 19.a5](armsprint/nh6/today/qb8/a5/). Neither sacrifice has a verdict.
* In a separate line after 9...g5, [two move orders converge](armsprint/g5/rc8/) and [six replies to 19.Rxb1 lose in both histories](armsprint/g5/rxb1/). The [19...Ke6 follow-up](armsprint/g5/rc8/extra/) adds a seventh defense beaten after 14.Ke3.

* Against 9...Bd7, [12.Re3 covers 20 of 21 replies](armsprint/nh6/today/finalreply/). On the remaining 12...Qb8 path, [only 17.Rh4 and 17.Rh6 can still win](armsprint/nh6/today/qb8/) after 16.Nxd2 g5. With 17.Rh6 Bxh6 18.Ke3, [18...Bf8 is still open](armsprint/nh6/today/kb5/). The counts at moves one and three have not changed.
* In another line, the [17.Be6 proof](armsprint/bh3/king/e4/) survived independent replay. A different plan eliminated 23 unfinished decisions. Reusing prior choices reduced the measured sum of successful stages from 39.77 s to 22.61 s. The same method still exhausted the budget against ...Be7.

* Under 3.a4, [two plans against 9...Bd7](armsprint/nh6/today/bd7/) each have one open reply out of 20. The [9...g5 study](armsprint/g5/next/) rules out two Black plans. Against 9...Bh3, White wins against [13...e6](armsprint/bh3/rh6/) and [ten of fifteen replies to 15.cxd7](armsprint/bh3/king/) in a different line. None settles 3.a4.
* Reusing White choices between the two rook lines cut mean CPU completion time including both verifiers from [75.64 to 40.01 seconds](armsprint/bh3/king/reuse/) and [66.75 to 39.31 seconds](armsprint/bh3/rh6/knight/reuse/) in the opposite direction. These two known wins share over 2.55 million states. Both trials start with existing plans and decoded moves.

* [Two routes against 3.f4](armsprint/f4/) reach the same position after 5...e6. Black wins against 18 of 21 replies. In a later branch, [16.Ng5 is the sole White win in two positions](armsprint/f4/qd5/ng5/). Both Black moves lose despite beating all 19 other replies. The count at move three is still 13 of 22.

* [Two fourth moves now have Black wins](armsprint/revisit/), 3.Na3 e6 4.f4 and 3.b4 e6 4.f4. A new scheduling rule sent one previously untried wide-group child to Black repair on each machine. All four live assignments matched the test predictions.

* [The shared 13.g4 line](routes/shallow/h3/gpawn/f3/rook/) reaches 17 of 18 White replies after ...e5 with d4 still open. Two other studies test [knight promotions under 3.g4](armsprint/g4-today/) and [three replies to 9.Rxh2 under 3.a4](armsprint/nh6/today/). The opening counts have not changed.

* [Jointly choosing moves across 47 positions](routes/shallow/h3/cover/) reduced queued boards from 167 to 116. A second test timed both verifiers. Prioritizing single gaps first found the same one parent in 2.77–3.93 seconds on this known fixture. Black wins after 13.Kd1 h5 14.g4.

* In the 13.g4 g5 plan, [14.f3 and 14.f4 lead to one shared unresolved position](routes/shallow/h3/gpawn/f3/). The other gap is 14.Kd1, where [14...Rd8 covers 13 of 16 White replies](routes/shallow/h3/gpawn/kd1/). Both gaps remain open.

* [10...gxh6 loses to 11.cxd7](routes/shallow/h3/gxh6/) after 9...Kd7 10.Rxh6. Both capture orders pass replay of one 11,672,674-state strategy. Only 10...Kxc6 can still win for Black. The [g-pawn study](routes/shallow/h3/gpawn/) excludes two more Black continuations on move 13 and identifies three gaps in each of two plans after 13.g4 g5.

* In the two 6.a3 lines, White [refutes both sacrifices on d7](routes/shallow/bishop/pawn/) and covers [11 of 15 replies to 15.Bh5](routes/shallow/bishop/pawn/bh5/). After the other 13.Bh3, [16.Rxg4 covers 12 of 13](routes/shallow/bishop/knight/) with 16...Bg7 still open. Neither 13.Bh3 has a verdict.

* [9...Ng8 loses to 10.Rxe8](routes/shallow/h3/ng8/) in both capture orders after 6.h3. Splitting the search across all four machines gave a 7,864,786-state strategy. Only 9...Kd7 remains among 13 replies to 9.Rxa8. The 3.Qa4 plan remains open.

* White [beats 9...Ng4 and 9...Nf5](routes/shallow/h3/knights/) in both capture orders. This rules out eleven of the thirteen replies to 9.Rxa8.

* [Optional en passant move reuse](alternatives/bc6/capture/#reusing-a-move-with-an-inactive-en-passant-field) now finds the third history automatically. Both rule engines rechecked the resulting strategy.

* After 6.h3 in the 3.Qa4 plan, [Black must play 8...Qa8 to have any chance of winning](routes/shallow/h3/). All fifteen alternatives lose after either capture order. Nine of thirteen replies to 9.Rxa8 have checked White wins in this first set.

* With [26.Rf4 in the c6 line](calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/kc2/rook4/), five alternatives to 28...g2 each left more White replies open at the test budget. Black wins against 30.h6 on one king promotion line.

* White [wins against 18...c5 with a king promotion](alternatives/bc6/capture/) in the 1...Nc6 line. The four other promotions lose. The winning continuation survived an en passant and clock difference in a second move order. Only 18...Kf7 remains after 18.fxe3.

* The two [13.Bh3 histories](routes/shallow/bishop/) in the 3.Qa4 plan now lead to different tests. In one, Black has 19 of 22 wins at move 15. In the other, White refutes 10 of 13 Black choices after 15.Nxa3.

* In the 1...c6 line, [26.Kc3 loses to 26...Bxc1 27.Rxc1 Rg8](calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/kc2/rg1/). Both engines checked 7,882,454 states, covering all 29 replies to 27...Rg8. Three related positions remain open, one after 26.Kc2 and two after 26.Rf4.

* A [Black strategy against 3.Qa4](routes/shallow/) uses 3...Nc6. Seven histories remain open in this plan, all on White’s 13th move. The two occurrences of 13.Bh3 require separate proofs.

* [Black wins after 29.Kc2 and 29.Ra1](calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/kc2/) in the 1...c6 line. Both wins use bishop promotion. These brought coverage to 18 of 19. The later 26.Kc3 proof includes the last reply, 29.Rg1.

* [Replaying other opening proofs](alternatives/import/) covers 12 of 21 replies to 1.c4 g6 2.g4 and 11 of 20 replies to 1.c4 Nh6 2.g3. Three of the 23 wins escaped the direct search at the test budget.

* In the 1...Nc6 2.b4 line, White [wins against 25...h5](alternatives/bc6/overlap/ne7/king/h5/assemble/) after promoting to a king. Both verifiers accepted the 38,317,136-state strategy. The [last reply to 28.Rxh3](alternatives/bc6/overlap/ne7/king/h5/kg6/rh7/finite/) needed 66 components. After 25.axb8=K, two of twelve replies are now covered.

* In the [17.Kc2 Na7 follow-up](b6/mixed/king/last/), Black defeats 19.Bb5 and avoids defeat against 19.f4. Ten of the 25 White moves after 18.Kb3 axb3 could still win.

* [White wins with 16.e4 after 15...Nf6](routes/na3/guide/) in the 3.a4 line. Both checkers accepted 3,809,186 states after 13.f3 and again after 13.f4 with en passant. A seven-position test found four wins with direct search, none with fixed suggestions and five when trying the suggestions first.

* Extracting a winning continuation from an unresolved search led to [29.a3 f5](calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/a3/). Black now wins against 16 of 19 moves at this point in the 1...c6 line. The remaining three are 29.Kc2, 29.Rg1 and 29.Ra1.

* After 16.Ra1 d5 in the [3.b6 bishop line](b6/mixed/king/), 17.Kc2 Na7 rules out 30 of 33 White replies. In another line a second Black king can avoid defeat after 20.Be2 under either pawn capture history. The safety check visits 20,808,481 states.

* A [paired test on 896 histories](routes/prefix/) found that filtering repeated positions up front cost two Black wins at the same slot limit. Retrying blocked lines selectively led to two checked wins against 11.Rh1 in the 3.b6 line.

* [Two rook lines reach the same move-16 position](routes/merge/rook/common/). Every Black deviation along these paths is a verified White win. The shared position is unresolved, with 61 White wins in 220 replies to eleven candidates.

* The [29.a4 certificate](calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/last/) brings Black to 15 of 19 checked wins after 28.Rh2 gxh2 in the 1...c6 line. The final strategy covers all 18 White replies to 29...f5.

* [Checking for repetitions before the search root](routes/merge/nf3/next/) changed 18...Kb7 to 18...a6 at the same search budget. Both verifiers accepted 150 trees in the new run and none in the original. Seven of 14 replies to 18...a6 are now checked.

* [3.b6 with different plans for the two captures](b6/mixed/) has 122 verified White wins around five unresolved positions. It tests whether 2...d6 can force a Black win.

* [White wins in two rook move orders](routes/merge/rook/) invalidate a line proposed for Black after 5.f3 and 7.exf3. Five of seven replies are now checked across two different White moves. One reply remains for each.

* After 5.f3 and [7.Nxf3](routes/merge/knight/), Black can reach 16.Bxd2 with verified wins against all 73 earlier White alternatives from that seventh move. Twelve of 15 Black choices at the endpoint lose. The other three remain open.

* [10.Na3 loses under 5.Nf3](routes/merge/nf3/) in the 3.Qc2 line. Joining 65 prior wins to two new ones removes two of 16 unresolved positions in that plan.

* In the separate 1...c6 line, [28.Rg4 Rxg4](calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/rh2/) is a verified Black win covering 6,588,734 states. White has just 28.Rh2 left to test after 27...Rg8.

* White can [avoid defeat by promoting to a bishop](routes/merge/promote/) at 14.fxg8=B in the 3.Qa4 line. This rules out 13...Rg8 for a Black proof in that strategy. All eight replies are checked, six as White wins and two with White safety certificates.

* [Black wins against 5.e4](routes/merge/) after 3.Qc2 Bb7 4.Qxh7 Rxh7. Reusing checked subtrees in an earlier plan left six positions, and two four-piece searches completed 5.e4. All four GB10s replayed the 1,159,594-state proof. Only 5.f3 and 5.Nf3 remain under 4...Rxh7.

* In the [3.b6 axb6 bishop plan](bishop/lab/shared-nine/), White wins against 11 of 19 Black replies after either 7...Na6 8.Rxa6 g5 9.Nxg5 or 7...g5 8.Nxg5 Na6 9.Rxa6. Both checks passed for all 22 histories on each of the four GB10s.

* In an [order-balanced 3.a3 test](final/a3/race/) a CPU scheduling change brought mean time to verified proof to 52.77 s. One CUDA batch plus CPU repair averaged 53.76 s. Both succeeded in all eight repeats per method. This one solved branch gives no clear hardware winner.

* A fresh run [reproduced 3.a3 in 80.43 seconds](final/a3/siblings/) with both checks. Starting the same way on each of the nine remaining moves used 13.32 billion expansions without resolving another third move. A short time on the solved example gives no reliable forecast for the rest.

* [Testing the same 5...Qd7 tactic](final/a3/transfer/other/) led to White wins on the 3.b3, 3.Qc2 and 3.Na3 lines. In the 3.f4 line Black wins after 5.Nxg5 Qd7, but 5.fxg5 is another legal capture. All four third moves remain open.

* The 3.a3 strategy [breaks down on 3.a4](final/a3/transfer/). After 3...Bh3 4.Nxh3 g5 5.Nxg5 Qd7, White wins with either knight capture. Against 6...Qxb5, only 7.axb5 wins in both lines. Two Black fifth moves remain unresolved.

* In the 3.b6 cxb6 line, [9.b4 loses to 9...h4](bishop/lab/hpawn/advance/). This raises coverage after 7...h5 8.Nxf7 Kxf7 to 16 of 19. Three White choices remain open there. The 9.h3 strategy still has three missing replies at moves 16 and 17.

* After 1...c6 in the rook line, Black wins on [32.Kd3 via ...Kd7](calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1b/remaining/) and [32.Rh3 via ...Nxh3](calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/rh3/). Only 32.Rh2 remains open among 19 choices after 31...Ng5.

* **Black wins after [1.c4 b5 2.cxb5 d6 3.a3 Bh3](final/a3/).** Both 4.Nxh3 and 4.gxh3 lose. All four GB10s independently replayed the 237,076-node tree. A separate CPU search from 3.a3 with an empty database found another checked strategy. Coverage rises to **13 of 22**. Nine third moves remain open.

* [Black wins after 32.Rh1 Nf3](calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/rook/) under 1...c6. The complete strategy across 19 White moves uses 3,739,586 states. Four separately checked subtrees alone totalled 10,205,699 states before merging.

* [Sharing both checks across transpositions](bridge/transpositions/) reduced mean verification time from 19.65 s to 3.05 s on six histories and 1.77 s to 0.865 s on two. In the 1...c6 line Black wins after 32.Rh3 Nxh3 33.Kd3 Kd7 despite the different draw clock. The four-worker test covers verification only.

* After 3.b6 axb6 the [17.Kc2 sacrifice loses in six move orders](b6/reorder/kc2/). The mandatory capture leads to 21 White replies. A single compressed graph covers all of them and both verifiers rejected the quiet alternative.

* In the 1...c6 rook sacrifice, [32.Kd3 Kd7 now covers 18 of 19 replies](calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1b/). Six of nine White moves are proved losing after the last reply 33.Rh2 and 33...gxh2.

* After 30.Rh1 Rh4 31.Rxh4 Ng5, [four of 19 White moves remain](calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/). Both verifiers accepted 54 trees including descendants. A fresh CPU run reproduced every tree and expansion count.

* Under 1...c6, [29.a4 Rxa4 30.Rh1](calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/) has verified White wins against 19 of 27 Black moves. All eight unresolved moves use the rook. In particular 30...Rh4 forces 31.Rxh4 and permits 31...Ng5.

* In the 3.b6 line [9.Qc2 loses to 9...Rh7](bishop/lab/hpawn/) after either 7...h5 or 7...h6 and the forced 8.Nxf7 Kxf7. Black beats 15 of 19 White choices after the double push and nine after the single push. Both defenses remain open.

* After 7...h5 both orders of [Kf2 and Rg1 around 9...Nh6](bishop/lab/nh6/rg1/) give White 21 verified wins against 26 replies. Both rule engines replayed the same three graphs and 18 short trees under both histories.

* After 7...h5 8.Nxf7 Kxf7 9.Kf2 Nh6 in the 3.b6 line, [Black beats 21 of 25 White moves](bishop/lab/nh6/). A separate [check of the 3.a4 line](armsprint/g5/nf7/cd6/) ruled out four of nine proposed Black captures under 15...cxd6.

* Under 3.b6 cxb6 in the g5 line, [White can avoid defeat against both 7...Qc7 and 7...Qc8](bishop/lab/rook/). Choosing 18.Rxd2 leads to two finite winning graphs and a 450-byte safety policy. Both checkers replayed the proof under all four move orders. This leaves six of 21 Black moves without a win or a safety strategy for White.

* [14.d3 and 14.d4 each beat 13 of 14 Black defenses](armsprint/bh3/nxh3/rd8/) after 13.Nxh3 Rd8. Both leave 14...Rb8 unresolved. After a rook sacrifice on a1 the d-pawn's position reverses the result.

* After [14.Nxf7 in the 12...Qb8 line](armsprint/g5/nf7/), White wins against three of five captures. Black still has 14...Kxf7 and 14...Qxc1. After the latter and 15.Nxd6 cxd6 the three White moves left are 16.Ra2, 16.Nc3 and 16.c7.

* **Black wins after 29.Kc2 Ng5** in the [1...c6 rook line](calibration-comparison/deep/extension/c6/bc8/follow/rooks/re4/). Both verifiers accepted a single 4,728,689-state graph covering all 17 replies. The earlier 29.a4 Rxa4 30.Rh1 remains open.

* In the [30.Ra1 study](calibration-comparison/deep/extension/c6/bc8/follow/rooks/ra1/), both 30...Re4 and 30...Rf4 cover 17 of 18 replies. After 31.Re1 Rxe1 Black wins on eight of eleven White choices. Three remain unresolved.

* [13...Kd7 loses after 13.Nxh3](armsprint/bh3/nxh3/). White must choose the promotion carefully. On c8 a knight wins, while on e8 the knight loses by stalemate and a queen wins. The full 6,455,294-state strategy passed both checks and seven of 14 Black options remain open.

* In the [15.Nb5 line](armsprint/bh3/nb5/), White has checked wins against **12 of 13** replies to 18.d4 and **8 of 11** after 18...Bh6 19.Bxh6. The three gaps are 19...a6, ...Rd8 and ...h4. Both 15...Kd7 and 15...Rd8 remain open.

* In the **1...c6** rook line, [30...Ne6 beats all 16 replies after 30.a3](calibration-comparison/deep/extension/c6/bc8/follow/rooks/rf4/). Only **30.Ra1** remains open after 29.Kc2 Ng5. Two terminal strategies passed both checks.

* In the **1...c6** branch, [two rook offers after 27...Rg8](calibration-comparison/deep/extension/c6/bc8/follow/rooks/) remain possible. One shared continuation shrank by 61%. For a fixed position the three-piece pilot strategy and its two checks took 15.36 s, versus 114.50 s with a four-piece stop. These are individual trials with different search limits.

* After **9...Bh3 10.Rxh3 Qc8**, [Black wins against 30 of 32 White moves](armsprint/bh3/). The proposed strategy leaves positions after 13.Nxh3 and 15.Nb5 unresolved. Only 15...Rd8 and 15...Kd7 survive the current White refutations.

* [Six new priority positions](routes/advance/) ran on four workers after 224 supporting trees passed replay. All four GPUs completed checked search batches, including three that had stopped receiving weekly assignments. The first CPU passes closed none of the six positions.

* After **12...Qb8 13.Ng5 Qxb2 14.Bxb2**, [Black can prevent White from winning](armsprint/g5/hold/). A static check excludes White stalemate in 26 opposite-color bishop endings, allowing for promotions. This is a non-loss bound. The other White capture 14.Nxf7 still needs a result.

* In the 9...g5 line **10.Rh4 gxh4 11.Bh3 Bxh3 12.Nxh3**, [12...f6 loses for Black](armsprint/g5/f6/). The 118,247-state White graph was independently replayed and regenerated byte for byte.

* After **9.Rxh2**, [White wins against 9...a6 and 9...e6](armsprint/extra/), bringing local coverage to 14 of 19. Against **9...g5**, [Black beats 26 of 28 White moves](armsprint/g5/). Two positions at move 11 decide that attempt. Neither has a verified verdict.

* After **25...Bh6** in the 1...c6 line, [four rook recaptures](calibration-comparison/deep/extension/c6/bc8/follow/rh4/) are still candidates. Black has checked wins against 19 of 22 White moves and against 11 of 13 in the continuation 26.Rf4 Bxf4.

* In the **3.g4** queen sacrifice, [13.Nf3 after 12...Kd8](calibration-comparison/deep/extension/remaining/queen/king/next/) wins against 18 replies and loses against 13...g5. The alternative 12...e5 has Black wins against **29 of 38** White moves. All six tested Black replies at move 12 remain unresolved.

* Under **3.a4 Nc6**, [six Black decisions](armsprint/nh6/) force either a known White loss or the position after 9.Rxh2. Both checkers verified the 41 alternatives and 12 White wins among the 19 replies at move nine. A Black win on any one of the remaining seven would rule out 3.a4.

* After **1.c4 c6** in the 19...Ne8 variation, [26.a3 covers 25...g2](calibration-comparison/deep/extension/c6/bc8/follow/a3/) for White safety. Both replays checked 47 winning trees and five non-loss policies. Testing the two verifiers while generating a candidate reduced one end-to-end run from 96.18 to 86.86 seconds. The other defense 25...Bh6 remains unresolved.

* In the [third-move census after 1.c4 b5 2.cxb5 d6](armsprint/census/), 12 White moves lose and ten are unresolved. Of 219 Black replies to the latter, White has 115 checked wins. Only six positions have been narrowed to one fourth move by actually ruling out alternatives. In 31 others the fourth move was forced to begin with.

* After **1.c4 b5 2.cxb5 d6 3.b6 axb6**, [switching to 12.Nf3](b6/reorder/) gives three new target positions. A White win on any one route suffices against 3...axb6. Both verifiers accepted 180 supporting strategies and a separate Black refutation of 16.Kc3. The three targets remain open.

* Under **19...Ne8 20.Ng5 Nf6 21.Nxh7 Nxh7 22.h5**, [six additional White safety strategies](calibration-comparison/deep/extension/c6/bc8/follow/rise8/) passed full replay together. The two Black options 22...Bh6 and 22...e5 remain open on this line.

* [Jointly choosing the two largest continuations after 30.Kc7](alternatives/bc6/overlap/ne7/king/h5/kg6/rh7/compact/) reduces the number of distinct six-piece exits from 158 to 140. A different strategy reduces the full path count from 881 to 628. All three still depend on endgame tables.

* A second look at **5.Kxe2 Nd7** found a [queen sacrifice with five of six replies covered](calibration-comparison/deep/extension/remaining/queen/king/). The checked strategy against 8...axb6 stores 230,951 distinct states. After 8...Qxb2 there is still a chain of obligations through 12.Kxd2.

* In the **1...c6, 15...a6** line, White [can avoid losing after 19...Ne4](calibration-comparison/deep/extension/c6/bc8/follow/rise/). After 19.Nh3 we now have **15 wins, two additional non-losses and one unresolved reply**, 19...Ne8. These counts apply only at move 19.

* After **1.c4 b5 2.cxb5 d6 3.g4 Bxg4 4.Qc2 Bxe2 5.Qxc7 Bxb5**, [Black wins after three of six White captures](calibration-comparison/deep/extension/remaining/queen/continuations/). The thirteen remaining test positions resisted three further rounds with position reuse. This leaves 4.Qc2 undecided.

* After **28...Kg6**, [29.Rh7 Kxh7 30.Kc7](alternatives/bc6/overlap/ne7/king/h5/kg6/rh7/) gives a White strategy against all seven replies **conditional on six-piece WDL labels**. Both move generators rejected the 341-path draft. The corrected 881 paths passed under four histories. Expanding the table entries to terminal proofs remains open.
* Six [CPU and CUDA endgame comparisons](gpu/locked/) show where GPU search helps. On e4/e5 with two Black kings, propagation averaged 0.64 seconds on CUDA and 4.00 seconds on four CPU threads. The shared input took 40.95 seconds to create. One of the six classes was still changing at the quiet limit.

* On the **1...c6, 15...a6** line, White [can avoid defeat against 19...Ng4](calibration-comparison/deep/extension/c6/bc8/follow/pawns/closure/). After 19.Nh3 that gives 15 wins and one further safe reply among 18. Two remain open.
* On the **1...Nc6** line, Black [wins after 18 of 23 choices](recovery/strike/ten-g3/pilot/partition/e4/offers/) after 28...Kg6. A separate [policy for 32...Kh6](alternatives/bc6/overlap/ne7/king/h5/kg6/locked/) would keep Black safe assuming the six-piece table labels. We do not count that as an independently verified result.

* After **28...Kg6 29.e4 g4**, Black [refutes 23 of 27 moves](recovery/strike/ten-g3/pilot/partition/e4/rh7/). The 30.Nf3 example ends with a forced king sacrifice and stalemate. The [two knight offers at move 18](recovery/strike/ten-g3/pilot/partition/nh3/knights/) still need three more Black wins between them.
* In the **1...b5 2.cxb5 d6** defense, the [4.Qc2 test](calibration-comparison/deep/extension/remaining/queen/) found 37 White wins across 69 continuations. All five fifth moves remain unresolved. We also checked [four counterexamples to Black plans below 21.f4](alternatives/bc6/joint/retreat/kb4/f4/) and [measured symmetry reuse](alternatives/bc6/joint/safety/orbits/) up to six pieces.

* The [expanded opening comparison](calibration-comparison/deep/extension/remaining/) tests all 20 second replies after **1.c4 b5 2.cxb5** and a known 1.e3 control. Four White wins passed after 2.cxb5, including 2...Bb7. Among unconfirmed first replies where White has a choice, **1...c6** is still the best candidate for a Black refutation in both profiles. The four fully proved first replies are unchanged.
* White wins after [28...g4 29.e4](alternatives/bc6/overlap/ne7/king/h5/g4/) in both histories. The 29,226,740-state strategy leaves only **28...Kg6** among the ten moves after 28.Rxh3.

* White wins against [28...Kg7 with 29.Kc7](alternatives/bc6/overlap/ne7/king/h5/kg7/). After **28...Kg6 29.e4 g4 30.Ne2 gxh3 31.Kc7** White beats [eight of nine moves](recovery/strike/ten-g3/pilot/partition/e4/kc7/). Only **31...h2** remains at that position. Black's [answer to 18.Bc8](recovery/strike/ten-g3/pilot/partition/nh3/bc8/) brings **17...Kd8 to 11/15** in the other branch.
* [Faster verification](bridge/forward/) cuts the time for two independent CPU checks by a factor of 2.09 to 8.31 on four assembled proofs. The new [shared safety checker](alternatives/bc6/joint/safety/bundle/) tests several histories with one policy. In the **1...c6** line, [32.h5 is uniquely non-losing](calibration-comparison/deep/extension/c6/bc8/follow/king/forest/) for nine king locations reached in 65 ways. This safety result leaves the outcome open.

* [16.Nh3 Rxh3 17.gxh3 Kd8](recovery/strike/ten-g3/pilot/partition/nh3/) gives Black **10 wins against 15 White moves**. In the separate [28...Kg6 29.e4 line](recovery/strike/ten-g3/pilot/partition/e4/) White has verified answers to all seven king moves. **29...g4** remains open.

* In the **9.Kc3 Qc7 10.Kb4** line, [16.Na3 loses](recovery/strike/ten-g3/pilot/partition/na3/). **16.Nh3 is the last of 19** White moves outside the verified Black strategies after 15...Rh5. In a different branch White's win against [28...Kg8](alternatives/bc6/overlap/ne7/king/h5/kg8/) raises coverage to **7 of 10** replies to 28.Rxh3. White also beats [two replies after 28...Kg7 29.Kc7](recovery/strike/ten-g3/pilot/partition/kc7/). Neither count settles the earlier decision.

* **Four of twenty first replies** have [fully checked White answers](../../c4root/). The [96M-slot comparison](calibration-comparison/deep/extension/) looks most promising for White against 1...Nc6. It ranks 1...c6 as the toughest of four defenses. Known wins and losses overlap in [the follow-up](calibration-comparison/deep/extension/responses/), so we cannot assign odds or a date to a full result.
* [Automatic splitting](recovery/strike/ten-g3/pilot/partition/) completes 87 obligations after 17.cxd5. A separate **17...d3** strategy cuts the 9.Ne2 proof to **122,988 states**. Against **9.Kc3** Black refutes [16.Nc3](recovery/strike/ten-g3/pilot/partition/nc3/) in the 10.Kb4 line and [19.Kc5](alternatives/bc6/joint/retreat/kc5c2/) after either knight retreat in a 10.Na3 line. White wins against [28...Kf8](alternatives/bc6/overlap/ne7/king/h5/kf8/) in two move orders.
* After **1...c6**, White beats [three more replies to 18.Bf1](recovery/strike/ten-g3/pilot/partition/white/) and [15 of 18 replies to 19.Nh3](calibration-comparison/deep/extension/c6/bc8/follow/) on the separate 18.Bc8 plan. Each strategy needs its own complete coverage.

* [Individual cold searches at every White second move](calibration-comparison/deep/extension/responses/) still favor **2.b4** after 1...Nc6 and **2.Nc3** after 1...c6. The control scores overlap. In the 1...c6 line White [wins against 11...fxe6](calibration-comparison/deep/extension/c6/fxe6/). The [11...dxe6 alternative](calibration-comparison/deep/extension/c6/dxe6/) remains open.

* [9.Ne2 loses to 9...Qc7](gpu/narrow/exchange/be6/). A second worker rebuilt all **20/21** Black wins in 9.86 seconds after **8...c5**. Only **9.Kc3** remains. [White beats 15/17 after 9.Kc3](alternatives/bc6/pawn/kc3/), leaving 9...b5 and 9...Qc7. In the 8...b5 variation, [29...Kf7](alternatives/bc6/overlap/ne7/king/h5/kf6/hold/) brings the 29.Ne2 plan to six verified wins in eight replies.

* In the 2.d4 line, [Black wins against 9.f4](recovery/nd4/advance/joint/rook/re8/) in both capture orders. A rook move repairs the clock failure in an 86,653,375-state subproof. The complete strategy from 9.f4 covers 86,662,977 states and leaves 9.Nf3, 9.g3 and 9.h3 at that earlier decision. The 2.d4 strategy now has 54 unresolved histories on 24 full FENs.

* The [96 million slot comparison](calibration-comparison/deep/extension/) again ranks **1...c6** as the toughest of four defenses and favors investigating **2.b4** after 1...Nc6. In the 14...d6 branch, [White beats 14 of 15 moves after 16.Bxc4](alternatives/bc6/overlap/nh6/). Only 16...Ne7 remains at that position. Both earlier gaps at move eight remain open.

* [White beats 14...Ke7](alternatives/bc6/overlap/king/) in both remaining move orders on the 7.e3 route. That leaves only **14...d6** after 11...e5 12.Na3 Qg5 13.g3 Qxe3 14.fxe3. Inside that defense [18...Ke6](alternatives/bc6/overlap/ne7/ke6/) brings one deeper position to 10/18.

* The [full route after 1...Nc6](alternatives/bc6/bridge/) has exactly **two gaps** on the 2.b4, 3.Qa4 and 7.e3 plan. White beats **14 of 16** Black replies to 8.Kxd2 after adding [8...Nh6](alternatives/bc6/joint/nh6/). Both 8...b5 and 8...c5 must still be answered. The assembled partial strategy visits 10,407,111 distinct states.
* After [8...c5](alternatives/bc6/pawn/) Black refutes 15 of 21 ninth moves, including 9.Kc1 and 9.Ke2. White can also change course earlier with [7.d3](alternatives/bc6/d3/). [Compact indexing](recovery/strike/ten-g3/pilot/memory/) reduces peak memory by 56% on a 2.37-million-state proof without a clear timing change.

* In [2.b4 Nxb4 3.Qa4](alternatives/bc6/joint/), two earlier White strategies against **8...c6** brought 7.e3 to **13/16** and 7.c5 to **11/15** after ...Rxd2 8.Kxd2. [Six times the search budget](calibration-comparison/deep/) still favors testing 2.b4. Black's most promising quiet defense in this comparison is ...c6. This result concerns a search score, with no proof at the opening.
* After 2.g4, [Black wins against 15.Kc3](recovery/g4-revisit/c5/) on two different rook sacrifices. The two histories share a 7,631,862-state proof. [Twelve other results](recovery/g4-revisit/c5/siblings/) bring coverage to 5/21 and 9/21 respectively.
* [Paired searches across 58 positions](calibration-comparison/) favor trying **2.b4 for White after 1...Nc6**. Black should also try **1...c6 and 1...g6**. The four comparable Black controls are too few for win probabilities. Some controls rely on external labels.
* After 2.Qc2, [White beats 21...a5](recovery/qc2-revisit/) in one 10.e4 line and [19...a6](recovery/qc2-revisit/bxa6/) in the other. The first result includes a proof against promotion to king that carries over to 140 histories.
* Under 2.d4, [12...Bd7](alternatives/d5/bd7/) gained twelve checked White continuations per move order. All four targeted positions remain open.
* **The count remains 15 of 22 after 1...Nc6.** In a [matched test against 1.e3](alternatives/control/) Black won against a larger share of White second moves in a known White win. The count measures completed work and does not predict the outcome.
* White beats **18 of 22 Black replies** after [2.g4](recovery/g4-revisit/). The four still open are ...b5, ...d5, ...f5 and ...Nb8. After [2.b4 Nxb4](recovery/b4-revisit/), Black beats 10 of 22 White third moves. Neither test settles a White second move.
* [Interrupted strategy completion](recovery/strike/ten-g3/pilot/RESUME.md) now saves legal moves and can resume around missing endgames. Only full replay can promote a proposal to a result.
* After 3.Qxb5 Nb4 4.Qxd7, [4...Kxd7](recovery/qb3-b5/king/) gives a second plan with **17 of 19** fifth moves verified. A 382,616-state strategy covers 5.Na3 under both move orders. [5.a4](recovery/qb3-b5/promotions/) and [5.Nc3](recovery/qb3-b5/sixth/) are still open on this plan. Both plans must be assessed separately.
* In a different branch after 2.Qa4 d5, [15.Nb5 rules out 14...Ng4](recovery/qa4-pawns/other/be8/). The check combines ten White wins with a 55,128,904-state strategy for avoiding defeat after 19.Be8.
* The [shared 3.Qxb5 position](recovery/next16/) connects 2.Qb3 and 2.Qa4. In the [4...Qxd7 strategy](recovery/qb3-b5/), 17 of 19 White fifth moves are covered. Only 5.Na3 and 5.Nc3 remain open. [Native CPU screening](recovery/qb3-b5/race/) verified four newly closed parents in a median 6.36 s versus 53.62 s for the baseline, but neither CPU nor CUDA completed any of four deeper targets.
* White can [avoid losing after 11...g5](recovery/qa4-nc3/second/) in one 6.Nc3 continuation. A 38,083,506-state certificate rules out this Black plan.
* The [direct non-loss test](alternatives/nonloss/) covered none of the seven remaining White second moves. The control failed on a known win, so these failures do not determine the outcome.
* In the 2.Qa4 line, [Black wins after 5.g4 Bxg4 6.Kd1](recovery/qa4-king/) in both move orders. A 7,958,851-state proof brings 5...Bxg4 to **14 of 19** replies. Five remain open. In three [pawn lines](recovery/qa4-pawns/), White wins against 6...Qxh1 with 7.e4.
* **Black wins after [1.c4 Nc6 2.Qa4 d5 3.Qxa7](recovery/qa4-pivot/rook/)** and after 3.cxd5 Qxd5 4.Qxa7. This strategy now needs one remaining position, [5.g4 after 3.Qxc6](recovery/qa4-c6/), verified in two move orders. Two of Black's four captures lose. The other two remain open.
* In 2.d4 the [updated Black choices](recovery/nd4/advance/joint/fork/) and the [new 16.Rxa6 proof](recovery/nd4/advance/joint/rook/) leave **56 histories and 25 full FENs**. Composing the proof back to 10.Kd2 succeeded in both move orders. [Two White moves against 9...Qa8](recovery/nd4/advance/bxa6/qa8/) now have only one possible winning Black reply apiece.
* In [a 2.Qc2 subline](recovery/nd4/advance/nxe2/rebut/), White wins against 17 of 18 replies to 9.Qxc7. Only 9...Bh3 remains open in that line.

## Earlier comparisons

* A [combined strategy for 2.d4](recovery/nd4/advance/joint/) had 175 unresolved histories across 73 full FENs. Direct CPU and GPU runs settled none of the initial 74 targets. Splitting two levels deeper and searching the last replies produced a 503,151-node Black win after 14.Bg2. Both original move orders passed verification.
* In [2.Qc2](recovery/nd4/advance/nxe2/), six Black replies were refuted across the six open White choices after 5...Nxe2. In a separate [19.g5 line](recovery/strike/ten-g3/e5/ka5/g5-replies/), White has wins against 18 of the 26 Black responses. Both opening branches remain unresolved.
* [Testing all CUDA candidates at a shallow budget](alternatives/sweep/) produced 1,800 verified parent results for the requested color versus 194 from [rotating the first 300](alternatives/rotation/). Counts include repeats across tests. The deeper experiment proved no tracked branch root.

## Ranking CPU retries with the GPU

In the [339-history test](recovery/nd4/), the ranked hybrid recovered all 121 outcomes in the union of the two engines. The slowest worker took 36.99 seconds to get there. Searching the rest of the GPU misses on the CPU brought that to 114.80 seconds without another result. The [next four assignments](recovery/nd4/advance/) cover seven boards in a proposed 2.d4 strategy and a different knight sacrifice after 2.Qc2. Neither second move is proved.

## An independent route through 1...Nc6

[**1...Nc6 covers 15 of 22 White second moves**](alternatives/), 68.2% of one decision. We recovered two strategies that had exceeded the export limit, then completed 2.a3 by preserving partial strategies across three searches. The other seven replies remain open. This route and 1...b5 use different positions. Their percentages cannot be added or converted into elapsed-time forecasts.

For the main 1...b5 defense, the [single-gap experiment](singles/) checks 637 candidate Black moves, the [transfer study](parallel/) replays 21,865 strategies across related lines, and the [king promotion](king/) and [bishop plan](bishop/lab/) give specific refutations and smaller unresolved subproblems. None supplies another complete White third-move closure.

The [1...d5 control](d5/) illustrates why coverage alone can mislead. Black beats 17 of 21 White choices after two forced captures, but the public explorer gives White a win with 3.g4. Our partial reproduction checks 310 White strategies. A [second transfer test](parallel/followup/) also finds five Black moves that fail inside the 3.a3 Na6 line.

## What would count as a solution?

After **1.c4 b5** White must capture with **2.cxb5**. After **2...d6**, White has 22 legal moves. A Black win against each one would prove that 1.c4 loses. The [updated assembly](final/a3/) checks 13, covering 1,036,595 expanded strategy nodes. In each remaining row, Black needs just one winning reply. Conversely, if every Black reply loses in any row, that White move defeats this defense. Other Black defenses to 1.c4 would still need study.

| White to play on move 3 | Worker | Black replies | White wins after a specific reply | Unknown replies |
|---|---|---:|---:|---:|
| Na3 | A | 27 | 11 | 16 |
| a4 | A | 27 | 22 | 5 |
| g4 | A | 1 | 0 | 1 |
| Qc2 | B | 27 | 13 | 14 |
| b3 | B | 27 | 12 | 15 |
| b6 | B | 2 | 0 | 2 |
| Qa4 | C | 27 | 11 | 16 |
| b4 | C | 27 | 18 | 9 |
| f4 | D | 27 | 15 | 12 |
| **Total remaining** | | **192** | **102** | **90** |

**Black has verified wins on 13 of 22 White third moves (59.1%).** The [3.a3 Bh3 proof](final/a3/) removes its entire row from the current queue. The original ten rows still have 115 White wins, one Black win and 103 unanswered Black replies. This measures coverage of one layer under one defense. It cannot estimate the fraction of computing time remaining. A single verified Black answer suffices in each row. Ruling out Black answers helps reject or redirect the strategy.

The earlier [3.f4 result](routes/f4/) rules out **3...a6 and 3...a5**. In both cases 4.bxa6 wins for White. Each history has a 241,795-node certificate. This reduces the 107 previously open Black replies to 105. Two other [transpositions](routes/) prove Black wins after **3.b4 e6 4.f3** and **3.b3 e6 4.a4**. Across the remaining Black replies, 705 White fourth moves still need classification in this snapshot. The [survey](reply/) reconstructs the earlier 709 targets.

Two additional Black replies lose after **3.a3**. The [same continuation](shortcut/) works after **3...a5 4.bxa6 en passant** and **3...a6 4.bxa6**. Replaying each history independently gives 100,928 nodes each. These eliminated two Black choices before 3...Bh3 was solved. The strategy was found during targeted work with manual decisions. After the first [blind attempt](results/report) stopped at 45 steps, a resumed [automatic search](shortcut/automatic/) found an 84,757-node strategy for each history, a 16.0% reduction. No historical novelty is asserted.

Under **3.b6 axb6**, [105 checked winning subtrees](b6/) cover all off-path Black replies in one proposed White strategy. One board remains open after **16.Ra1 d5**. The Black countersearch already refutes 17 of 34 possible White moves in the initial package. A proof for one surviving choice could remove 3...axb6. The [next screen](b6/duel/) checked all 288 replies across the other 17 candidates. Two of them transpose to a [common board](b6/twin/) with 12 White moves still unresolved. The other legal capture 3...cxb6 is a separate problem.

## A shared schedule for both sides

The [interior strategy compiler](routes/) assigns 21 distinct boards to the same CPU and GPU workers that search the opening. [3.b6 and 4.g4](bishop/) could refute the defense if White wins six missing positions. [3.a4 Bh3](a4/) and the six [promotion plans](reply/) aim for Black wins. A [counterexample](routes/na3/) shows why an almost complete plan can still fail. The [production audit](resume/PRODUCTION.md) separates GPU throughput from verified progress. None of these experiments establishes a sub-week solution.

## The search loop

```mermaid
flowchart TD
  L[Existing proof files and completed checkpoints] --> V[Replay at the exact move history]
  V --> B[(Local strategy library)]
  B --> S[Regenerate legal moves and count missing replies]
  S --> Q[Select a parent and the side to prove]
  Q --> C[CPU weighted depth-first proof-number search]
  Q --> G[Batched proof-number tree with resident CUDA searches]
  C --> X[Missing replies and alternative moves at earlier decisions]
  X --> G
  G --> H[Effort and proof-number estimates]
  H --> Q
  G --> V
  C --> V
  B --> E[Exchange compressed opening proofs]
  E --> V
  S --> A[Audit all 22 moves and assemble a complete certificate]
```

1. **Work backward from the opening.** [Settlement](settle.cpp) regenerates legal replies and checks the proof at every destination. [Scheduling](queue.awk) favors positions whose siblings are nearly covered. It ages old attempts, periodically switches sides and revisits wide alternatives. A forced continuation can identify equivalent jobs before dispatch. The legal histories stay separate.
2. **Keep solved siblings when a search runs out of budget.** [CPU repair](repair.cpp) loads a graph of legal prefixes, replays cached witnesses, and tries bounded DFPN with different costs. It can spend a fresh budget at the blocking position or try an earlier decision. After seven visits with saturated budgets the solver can redirect a repeat to new continuations. A partial graph only records structure and visit counts. [Attaching](attach.sh) the b6 package recovers its exact missing position from a fresh database.
3. **Use CUDA for a wide choice.** The [host tree](tree.cpp) selects independent searches for the [resident device service](../experiments/device/). The [scout](gpu/) escalates batches using sibling information. It also gets gaps from CPU searches interleaved across jobs. Each CPU job can offer up to 48 alternative moves. Checked alternatives and up to three additional candidates nominated by scores can re-enter that job. A nomination carries no game value.
4. **Rebuild before crediting a result.** GPU slices export mandatory opening cuts and up to 64 intermediate claims with 256 supporting leaves in total. [Validation](validate.sh) checks required leaves, reconstructs the exact target, and compares the sign against two replay programs. An incomplete optional cut is deferred. The worker waits for both streams before recounting its assignment.
5. **Share evidence.** The [SQLite library](book.hpp) uses WAL, compressed witnesses and exact board encodings. An unsafe short strategy can fall back to another history. Each retrieval is replayed against the destination prefix. Opposite outcomes abort insertion. [Exchange](share.sh) sends content-addressed opening proof bundles over existing trusted worker links. [Census](census.sh) rechecks all ten rows and the original twelve. Only an independently replayed full bundle creates a SOLVED marker.

The history checker rejects repetitions and conservatively rejects nonterminal quiet-clock risk. The second parser uses bitboards. Forced captures, en passant, non-royal kings, king promotion and stalemate all follow antichess. A cutoff, missing move, score, draw risk or failed worker remains unresolved. Table and engine hints never bypass replay. The [monitor](monitor/) reads existing completed snapshots without rewriting the older search.

## Reproduce from the public archive

On Linux use a C++23 compiler, Bash, GNU coreutils, tar, gzip, awk, zstd, SQLite 3 and development headers for SQLite and zstd. Start in a fresh build directory under the repository root. No GPU or private data is required to verify the published results.

```sh
p=$PWD/bench/deterministic/week
w=$PWD/build/week-check
bash "$p/build.sh" "$w"
bash "$p/replay.sh" "$w"
bash "$p/test.sh" "$w"
bash "$p/test-intermediate.sh" "$w"
bash "$p/test-policy.sh"
bash "$p/routes/test.sh" "$w"
bash "$p/routes/test-repeat.sh" "$w"
bash "$p/routes/test-repair.sh" "$w"
bash "$p/routes/pilot/replay.sh" "$w"
bash "$p/reply/audit.sh" "$w"
bash "$p/resume/test.sh" "$w"
A4_BIN="$w" bash "$p/a4/verify.sh"
BISHOP_BIN="$w" bash "$p/bishop/verify.sh"
A4_BIN="$w" bash "$p/routes/na3/verify.sh" >"$w/na3-check"
bash "$p/shortcut/verify.sh" "$w"
bash "$p/gpu/smoke.sh" "$w/scout" "$w/check" "$w/bits"
bash "$p/gpu/verify.sh" "$w/check" "$w/bits"
bash "$p/monitor/test.sh"
bash "$p/final/test.sh"
g++ -I. -O3 -std=c++23 "$p/test-book.cpp" -l:libsqlite3.so.0 -lzstd -o "$w/test-book"
gzip -dc bench/c4root/f3.json.gz | "$w/test-book"
bash "$p/results/summary.sh"
```

[Replay](replay.sh) starts with an empty index. It first checks the 112 White wins, 1,272,193 original expanded nodes and 1,239,824 after minimization including repeated continuations, the twelve Black arms and the partial b6 strategy. It then adds just the ordinary f4 capture, requires the production transfer to recover its en passant twin and reconstructs the new 114/105 census. The [a3](shortcut/) and [b6](b6/) directories contain separate from-scratch regeneration commands for the selected jobs.

## Reproduce the live configuration

The [live run](results/) is a warm-start experiment. It also uses previous private search checkpoints, the existing endgame index and a full-size CUDA service. The public replay does not need these. Exact work order will vary with the concurrent load. Each Linux worker needs its own disjoint d6-48 lane, a lane directory with the compatible server and request binaries, db.bin, and the existing sibling cache27/vault directory with its rank, four trusted peers and leaf shards. Configure SSH host verification in advance. Use the same remote state path on all workers. SHARE_PATH can override the exchange directory relative to the remote login directory.

```sh
# Set FOCUS to this worker's existing engine directory.
# Set STATE to a fresh private path. CUTOFF is one shared Unix timestamp.
bash "$p/bootstrap.sh" "$w" "$FOCUS" "$STATE"
cd "$STATE"
if grep -qx xc2c4b7b5c4b5d7d6b5b6 seed; then bash "$p/attach.sh" "$w"; fi
export MIN_FREE_KB=142000000 WORKERS=4 MAX_WORKERS=8 SCALE_AFTER=1798603200
export EFFORT=18 STEPS=152
nohup setsid bash "$p/start.sh" "$w" "$FOCUS" "$CUTOFF" >weekly.log 2>&1 </dev/null &
echo "$!" >weekly.pid
bash "$p/status.sh"
```

The later [interior assignments and mirror scan](routes/#live-setup) are opt-in. To use the [continued search](resume/) variant, run the following commands in the state directory with a new binary directory. These estimates carry no outcome. The production workers were preloaded from their earlier archives. An empty continuation database is sufficient for a fresh run.

```sh
next=$PWD/continued
bash "$p/resume/build.sh" "$next"
for f in "$w"/*; do
    if [ ! -e "$next/${f##*/}" ]; then ln -s "$f" "$next/"; fi
done
printf '%s\n' "$next" >resume.next
mv -T resume.next resume.path
```

One in seven GPU waves retains the original search. Interior and opening queries have separate databases. When a deep root is also a descendant of another root, the GPU alternates inner and outer assignments. The checkpoint also merges duplicate history estimates by visit count. This addresses an aborted checkpoint in worker C wave 36. Worker A wave 26 rejected a repeated prefix in a candidate alternative. The CPU now skips that proposal and retains the other jobs. Neither failed wave supplied a root certificate.

The example SCALE_AFTER is the recorded time the previous workload was due to end. Set a suitable future scale-up time on another system. Wait for the first census before using status.sh. The worker will delay dispatch below 36,500,000 KiB available RAM or the disk reserve. A cold GPU start requires another 48,500,000 KiB. A warm start checks the device allocation of the correct service. The new controller leaves unrelated services alone. It checks completed legacy snapshots every 30 minutes and exchanges opening evidence every 20 minutes or following a local gain.

To drain a worker, create STOP in its state directory and allow the current round to finish. Restart from the same directory and original deadline after clearing that marker. The per-worker lock prevents duplicate controllers. Never bootstrap over a running state directory. Keep proof archives and checkpoints. Use the SQLite backup API or a consistent offline snapshot to copy a live index, including its WAL state.

## Decision rule

With ten unresolved arms and 167 hours, the required average is **one additional Black arm every 16.7 elapsed hours across the cluster**. This is a required pace, with no assumption that arms have equal cost. A successful White defense can invalidate the whole route. An opening-level result occurs only after replay and composition. The [measured rounds](results/) have yet to produce an additional Black arm.

After 15 minutes without a local reply or arm closure, the scheduler rotates Black-directed work, deeper repair of narrow cuts and extra alternative screening. After six hours it increases Black priority again. If the global census still has ten unresolved arms after 24 hours of sustained operation, one wave in three directly tests Black answers to individual White continuations in wider sibling groups. This changes the decomposition even if new local wins keep resetting the short timer. A refuted d6 defense stops this campaign for review. A different defense would need its own complete coverage audit. No elapsed time, certificate rate or shrinking local queue establishes that the sub-week target is feasible.
