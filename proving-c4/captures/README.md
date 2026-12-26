# Which capture on a6?

Start at [17.Ba6](../../bench/c4root/bridge/). Black must take the bishop. All counts here assume the preceding moves.

## 17...Bxa6 loses

**18.Ne2 Bxe2 19.Rf1 Bxf1 20.h3 Bxg2 21.e5 Bxh3** wins for White. Every Black capture is compulsory. White still has the e5 pawn, but Black's e6 pawn blocks it and White has no capture. In antichess that stalemate wins for White.

## 17...Rxa6 remains open

18.Nf3 loses to 18...e5. Against the seven other moves, the first search tested **18...b2**. The table records that first pass. The follow-up below eliminates two of those candidates.

| White move 18 | White moves refuted on move 19 | Still to check on move 19 |
|---|---:|---|
| Ne2 | 16/18 | Ra1, Rc1 |
| Nh3 | 12/14 | Ra1, Rc1 |
| g3 | 6/7 | h4 |
| g4 | 6/7 | h4 |
| h3 | 6/7 | h4 |
| h4 | 3/9 | Rh2, Rh3, g3, g4, ~~e5~~, h5 |
| e5 | 6/7 | ~~h4~~ |

The 55 checked Black wins sum to 356,487 expanded nodes. The list counts move sequences. Several move orders transpose. A win for White against 18...b2 would still require checking every other legal Black reply to the chosen 18th move.

Run `bash proving-c4/captures/verify.sh` from the repository root. It reconstructs the line, checks the forced bishop sequence, replays the [Black strategies](rook.tar.gz) and compares all remaining pairs of White moves to [open.txt](open.txt). The independent verifiers use square arrays and never invoke the solver.

## Finishing 18.e5

**18.e5 b2 wins for Black** against all seven White continuations. After the last difficult move, 19.h4, Black plays 19...b5. The proof includes 20.Rh3 b4 21.Ra3 bxa3 22.Ne2 b1=R 23.h5 Bd7, with every White alternative covered. The full replay begins immediately after 18.e5 and contains 172,929 distinct states, 86,889 Black choices and 286,396,868 expanded nodes. The longest path is 108 plies.

The [second strategy in the archive](e5.tar.gz) rules out **18.h4 b2 19.e5**. Black again plays 19...b5. The two move orders can differ in the en passant field before Black's move. The verifier checks that the complete FEN agrees afterward. It also replays both strategies from their actual starting boards. The second proof has 164,927 states and 286,365,248 expanded nodes. These counts overlap. Neither strategy refutes 18.h4 on its own.
