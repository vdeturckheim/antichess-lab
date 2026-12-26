# Seven Black refutations after 17...Nxa6

The following position has eight legal White moves in antichess. The strategies in this directory prove that seven lose by force. **Only 18.Ne2 is unresolved by these seven proofs.** The [later tablebase result](../rc1/direct/) excludes a forced White win there too.

```
1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5
5.Qc2 Qxa2 6.Rxa2 Bc5 7.Qxh7 Bxf2 8.Qxg7 Bxe1
9.Qxh8 Bxd2 10.Qxg8 Bxc1 11.Qxe8 Bxb2 12.Rxb2 a5
13.Qxe6 fxe6 14.e4 a4 15.Rb3 axb3 16.b6 cxb6 17.Ba6 Nxa6

r1b5/8/np2p3/8/4P3/1p6/6PP/6NR w - - 0 18
```

| White choice | Winning reply | Distinct states | Upper bound in plies after White's choice |
|---|---|---:|---:|
| 18.Nh3 | b2 | 186,418 | 134 |
| 18.Nf3 | e5 | 13 | 12 |
| 18.g3 | b2 | 16,778 | 80 |
| 18.g4 | b2 | 4,177 | 42 |
| 18.h3 | b2 | 18,387 | 44 |
| 18.h4 | Nc7 | 120,633 | 78 |
| 18.e5 | Nc7 | 13,899 | 56 |

The new strategy answers 18.Nh3 with 18...b2. Its largest branch begins 19.Ra1 bxa1=N 20.Ng1 Bd7 21.h4 Nb3 22.h5 Ba4. This is one line in a strategy that covers every legal White reply. The [rook study](rook/) also checks the 19th moves individually.

Both 18.g3 b2 19.h4 and 18.h3 b2 19.Rh2 allow Black to win by promoting to a knight. These replies are sufficient for the submitted strategies. No uniqueness or optimality is claimed.

## Verify

Run `bash proving-c4/nxa6/verify.sh` at the repository root. This compiles the self-contained C++23 verifier, checks every prefix move from the initial board, enumerates the eight White choices, and compares replay statistics with [results.csv](results.csv). No external databases, search programs or GPU are needed.

Each .dag is named for White's 18th move. Starting immediately after that move, read one UCI move for each new nonterminal Black state during depth-first traversal. Try all legal White replies in lexicographic UCI order. Share completed states by exact board, side to move and en passant square. The expanded count includes the root and terminal leaves once per path. The verifier derives from this repository's `src/antichess.hpp`, `src/fen.hpp` and `bench/hard-search/check-dag.cpp`. It rejects cycles and reversible board repetitions after losing en passant rights. It enforces the 100-ply clock from the actual prefix and counts consecutive non-pawn, non-capturing moves. The rules require captures, allow non-royal kings and king promotions, forbid castling and award victory for having no pieces or no legal moves.
