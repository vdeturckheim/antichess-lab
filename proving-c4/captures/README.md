# Which capture on a6?

Start at [17.Ba6](../../bench/c4root/bridge/). Black must take the bishop. All counts here assume the preceding moves.

## 17...Bxa6 loses

**18.Ne2 Bxe2 19.Rf1 Bxf1 20.h3 Bxg2 21.e5 Bxh3** wins for White. Every Black capture is compulsory. White still has the e5 pawn, but Black's e6 pawn blocks it and White has no capture. In antichess that stalemate wins for White.

## 17...Rxa6 remains open

18.Nf3 loses to 18...e5. Against the seven other moves, try **18...b2**. White must then find a move in the last column to have any chance of winning. These candidate moves are unproved.

| White move 18 | White moves refuted on move 19 | Still to check on move 19 |
|---|---:|---|
| Ne2 | 16/18 | Ra1, Rc1 |
| Nh3 | 12/14 | Ra1, Rc1 |
| g3 | 6/7 | h4 |
| g4 | 6/7 | h4 |
| h3 | 6/7 | h4 |
| h4 | 3/9 | Rh2, Rh3, g3, g4, e5, h5 |
| e5 | 6/7 | h4 |

The 55 checked Black wins sum to 356,487 expanded nodes. The list counts move sequences. Several move orders transpose. A win for White against 18...b2 would still require checking every other legal Black reply to the chosen 18th move.

Run `bash proving-c4/captures/verify.sh` from the repository root. It reconstructs the line, checks the forced bishop sequence, replays the [Black strategies](rook.tar.gz) and compares all remaining pairs of White moves to [open.txt](open.txt). The independent verifiers use square arrays and never invoke the solver.
