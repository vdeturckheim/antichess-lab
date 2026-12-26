# What the pawn on a6 remembers

Two games begin **1.e3 e6 2.Ba6**. Stop here and ask Black to take the bishop. Now turn away, have someone play White’s next move, **3.b4**, and ask them to tell you how many legal moves Black has. Even with your eyes closed you can tell them which Black piece took on a6.

One reply? The pawn made the capture. Two? It was the knight. A knight on a6 can take on b4. A pawn on a6 attacks b5. In either case the bishop on f8 can see b4 through e7, d6 and c5. The difference between a forced move and a choice was settled a turn ago.

This small experiment is a good way to train memory. Remember a consequence of each move and you will have a way to recover the move itself when you forget it.

## A six-position exercise

Make a rectangle with six spaces on a piece of paper. Put **e6, e5, c5** across the top. Put **bxa6, Nxa6** down the side. Set up each game through 3.b4. Write the pieces that can take the pawn in each space. Keep your finger on the piece at its starting square while you check that its path is clear.

The first two columns should be identical. In the pawn row you wrote B, in the knight row B and N. The last column is different. The e-pawn still blocks the bishop, and there’s a black pawn on c5 looking straight at your gift. The answers are **cxb4** in the pawn row and **cxb4 or Nxb4** in the knight row.

Which row should you practice first? In close November games that reached Black’s recapture on a6 after ...e6, 2,054 used the knight and 1,831 the pawn. After ...c5 the count was 789 to 141. After ...e5 the order reversed, 267 to 901. In the last case you might spend most of your practice time on the forced bishop capture. In the first, deliberately alternate the rows. This is a better use of the numbers than choosing a favorite recapture by its win rate.

There is a useful trap in those denominators. Some games stopped as soon as the bishop went to a6. They contribute to the result of the offer, but they have no recorded recapture. A count of recaptures answers a slightly different question from a count of offers.

## Game one • The queen appears twice

Play through [4WwGJMUo on Lichess](https://lichess.org/4WwGJMUo) with the moves hidden. You are White. Your immediate task is to spot which Black moves can be ignored, even when a capture is compulsory.

**1.e3 e6 2.Ba6 Nxa6 3.b4 Bxb4 4.Qg4 Bxd2.**

The knight could have taken on b4. The bishop did, leaving the knight on a6. White put two pawns within reach of the queen. Black took on d2. Before you answer, imagine I cover the last two ranks of the board on White’s side. Can you still see two legal moves?

![White to play. Write three captures in the bottom strip and two above it.](../figures/qfive.png)

From g4 the queen can take g7 along the file or e6 along the diagonal. Downstairs the knight, bishop and king can take on d2. If you found the queen on d1 too, you’ve put her back where she started. This error is so easy to make that I like to touch the empty square when I play Qg4.

The choice in the game, **5.Bxd2**, was unusual. In 347 close games where White moved here, 230 took g7 and 50 took e6. Only 23 played the bishop, another 23 the knight and 21 the king. The bishop has a practical feature you can work out without knowing any of the counts. Put Black’s knight on b4. Can you take it with either a long diagonal or a long rank?

**5...Nb4 6.Bxb4 c5 7.Qxg7 cxb4 8.Qxf7 Kxf7.**

On move six the bishop from d2 and the queen from g4 both saw b4. The queen still had both pawn captures too. White used the bishop. Now the bishop itself could have taken the new pawn on c5, but White let it live. Follow the pawn that has just taken the bishop. Four Black turns from now that pawn will be the most powerful piece on the board.

**9.Nc3 bxc3 10.Kd2 cxd2 11.Re1.**

![Black to play. The pawn that began on c7 has five ways to take the rook.](../figures/queenless.png)

What would you promote to if you wanted to get rid of the promoted piece quickly? Write an answer for each of the five promotions. For a knight trace the jumps from e1. For the bishop look toward h4. For the king remember that there is no check. For the rook trace the first rank until the first occupied square. Finish with the queen and combine the rook and bishop answers.

There is a second question here. Can Black save the game by choosing a different promotion? We gave each resulting position to the solver separately. All five have verified White wins. Think about what that permits you to infer. At the diagram Black has only those five moves. You could therefore attach the five winning strategies to the diagram and establish a White win there too. You could not take the same shortcut all the way back to **3...Bxb4**. We have walked straight past several choices.

**11...dxe1=Q 12.Ne2 Qxe2 13.e4 Qxe4 14.Ra1 Qxc2.**

Black’s new queen took the knight, then the e-pawn, then the c-pawn. Only the last of these was a choice between as few as two captures. At move twelve the queen could also have taken h1 or f2. At thirteen it could have taken f2 or c2. At fourteen its other target was g2. A promotion to a queen gave Black a lot to think about in a position where thinking could no longer save the game against perfect play.

**15.a3 Qxf2 16.a4 Qxg2 17.Ra3 Qxh2.**

Now remove the queen at h2 with your fingers for a moment. See the other queen on d8? Follow the diagonal through c7 and b6. Mark the square where it reaches the a-file. Put the h2 queen back.

![White to play. Win with a rook and a pawn against two queens and their company.](../figures/elevator.png)

## Which floor for the rook?

Choose a move you could explain to a friend in fifteen seconds. You have ten legal moves. The rook can cross the third rank or go down one or two floors. The pawn can go up. No capture is available to White.

**18.Ra2!** The queen on h2 sees the rook along the second rank. The other queen cannot take the pawn on a4. No Black piece has another capture. **18...Qxa2 19.a5**. Now count again. The queen on a2 can take up the file. The queen on d8 can take down the diagonal. Black can choose which queen to use, and White wins either way. The game ended **19...Qaxa5**, 1–0. The extra a in the notation identifies the queen that started on the a-file.

If you chose **18.Rg3** or **18.Rh3**, keep your answer. Each puts the rook where the h2 queen has to take it. After 19.a5 the d8 queen takes the last pawn. This is an easier calculation than many players expect. A second enemy queen can be a considerable convenience.

Try evaluating **18.Ra1** with the same test. Does either queen have to take it? From h2 the queen reaches g1 and g3 diagonally, nowhere near a1. From d8 the queen reaches a5. The rook has given Black time. The checked result after Ra1 is a win for Black. So are **Rb3** and **Rc3**. Conversely **Rd3, Re3** and **a5** also win for White. Our search left **Rf3** undecided. You can get a point over the board without ever knowing the value of that move.

> An excellent practical move is one whose entire defense you can see. Save the question of how many other moves win for the analysis board.

## Game two • The extra step

Replay [z7NRRCjV](https://lichess.org/z7NRRCjV). Keep the first diagram in mind. This time the pawn takes on a6. We’ll find out where it ends up seventeen moves later.

**1.e3 e6 2.Ba6 bxa6 3.b4 Bxb4 4.Ba3 Bxd2 5.Kxd2 c5 6.Bxc5 Qh4 7.Bxa7 Qxh2.**

White offered the second bishop on a3. Black was allowed to take it but took on d2 instead. White’s king stepped off e1. The bishop on a3 survived, took on c5 and continued to a7. Black has just declined to take that bishop a second time. The queen could also have taken f2.

![White to play. One capture will open the h-file. The other removes a knight.](../figures/double.png)

**8.Rxh2 Rxa7 9.Rxh7 Rxh7.** Compare **8.Bxb8**. It would leave the queen on h2. In the game the a7 bishop disappeared and both h-pawns came off. Black’s rook on h7 now has a clear path down the file. Look for two pieces you could put on that file, each closer to home than the one before.

**10.Qh5 Rxh5 11.Nh3 Rxh3 12.gxh3.** The g-pawn ends the journey. If you imagined a third offer, check whether you have the right to make it. White had to take the rook.

**12...d6 13.Nc3 e5 14.Rf1 Bxh3 15.a3 Bxf1 16.Nb5.**

A new bishop has taken over the job of the rook. It traveled from c8, through the square vacated by the d-pawn, to h3 and then to f1. White has just put the knight a long way from it. Trace the diagonal back across e2, d3 and c4.

![Black to play. The pawn on a6 and bishop on f1 can both take the knight.](../figures/twin.png)

**16...axb5 17.a4 bxa4 18.c4 Bxc4 19.Ke2 Bxe2.** The first of those captures brought the old b-pawn back to the b-file. The second moved it off again. At move seventeen Black could have used the rook on a7 instead. We verified White wins after either sixteenth-move capture and after either seventeenth-move capture in the game line. That makes Nb5 worth remembering as a move that survives a choice of takers.

Now comes the exercise I would keep if I could take only one diagram from this chapter.

![White to play and win. Before you calculate, name every legal move.](../figures/fthree.png)

White has two pawns left. **20.f3, 20.f4, 20.e4**. The e-pawn has moved once already. The f-pawn still has its double step. The bishop on e2 attacks f3. The pawn on e5 attacks f4. There is a taker on both squares. Why should it matter which you choose?

Calculate by moving the **taker** in your head. On f3 the bishop attacks e4. On f4 the black pawn attacks e3. That second fact sounds wonderful until you ask who moves next. White must take that pawn. The supposed taker will be gone.

**20.f3 Bxf3 21.e4 Bxe4**, 1–0. In just three half-moves after the push, the winning strategy is over. Now replay **20.f4 exf4 21.exf4**. Your last pawn has been dragged off the e-file. The bishop on e2 cannot take it on f4. Black has a free turn, and our independent replay of Black’s certificate establishes a Black win. The tempting **20.e4** also loses. Black starts with **20...d5**, putting a pawn in the path of the e4 pawn’s compulsory capture.

## Take the lesson away from the diagram

Write a card with no board on it. On one side put “The taker attacks my last pawn.” On the other put “Where will my last pawn be when it is the taker’s turn?” This question catches a specific mistake. If the last pawn must take its attacker, an attack on its current square can be worthless. If it is completely immobile, the same position may already be a win by stalemate.

Play the two endings from the Black side tomorrow. In the first, choose the less conspicuous queen. In the second, explain out loud why you would welcome the extra pawn step. If you can do that without a diagram, you have retained a reason to play the moves.
