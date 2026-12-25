# What will I have to take next?

When choosing between sacrifices, play each opponent capture in your head. **Prefer the move that makes them capture and leaves you free to choose a quiet move afterwards.** If two moves pass, try the one with fewer replies first. Count every legal capture on the board, including captures by another piece. Check for stalemate before counting anything else.

## Try it with four pieces

White has a bishop on g6 and a king on d1. Black has a queen on b7 and a knight on a1. White moves. Kings are ordinary pieces.

* **1.Kc2** invites **...Nxc2**, but your bishop must then take the knight. You gave away a piece and got one back.
* **1.Bb1! Qxb1 2.Kc1 Qxc1** wins. Black has exactly one move each time. The king steps right next to the queen.

`8/1q6/6B1/8/8/8/8/n2K4 w - - 0 1`

The recapture warning has exceptions. In **2v2 trial 62**, White Ka1 Bh6 versus Black Nb3 Nc5, **1.Be3 Nxa1 2.Bxc5** deliberately takes a knight. Both remaining defenses lose. After **2...Nc2 3.Ba3 Nxa3** or **2...Nb3 3.Bd4 Nxd4**, White has nothing left. The simpler rule found this proof and the recapture rule missed it.

## Two traps from the starting array

After **1.e3 d5** or **1.e3 d6**, play **2.Qg4 Bxg4 3.Kd1 Bxd1**. Black must take both offers. Remember where the d-pawn landed.

* **...d5** leads to **4.a3 Bxc2 5.Ra2 Bxb1 6.Nh3 Bxa2**.
* **...d6** leads to **4.Nc3 Bxc2 5.Bd3 Bxd3 6.Ne4 Bxe4**.

[All 76 continuations in PGN](lessons.pgn) start at the decision position. The [text version](lessons.csv) includes the opening moves. Each row has one forced reply at every opponent turn from that point. No claim that the earlier setup is forced. The sample includes 76 of the [77 shortest trees](README.md). One branched and was excluded. Among 1,022 forced replies, every one was a capture. On 981 winner turns with a choice, only 84 had a unique move forcing exactly one capture. Look further when multiple sacrifices work.

**Keep your blocked pawns.** Of these 76 selected short wins, 75 end by stalemate, including 45 with two pieces left. In the [23-node study](README.md), 8.Rb1 lets Black play the compulsory ...gxh3. That pawn locks h2 for the rest of the game. A bishop eventually locks f2. White wins with both pawns still on the board.

## Does the advice survive testing?

We sampled three million pawnless diagrams with White to move. We kept positions with at least one winning move and at least one drawing or losing alternative. Move ranking sees only legal moves. The [public Syzygy tables](../cross-check/README.md) supply the labels. We count cursed wins as wins and blessed losses as losses, ignoring move counters. For ties, average over all top candidates equally, then weight every eligible position equally.

| Material | Turn | Positions | Random | Fewest replies | Check recaptures then fewest replies |
|---|---|---:|---:|---:|---:|
| 2 vs 2 | quiet | 413,308 | 38.4% | 77.1% | 89.5% |
| 2 vs 2 | capture | 50,421 | 47.8% | 85.4% | 92.0% |
| 2 vs 3 | quiet | 308,801 | 46.5% | 78.3% | 93.4% |
| 2 vs 3 | capture | 116,889 | 47.8% | 81.5% | 92.7% |
| 3 vs 2 | quiet | 301,673 | 39.9% | 66.9% | 91.0% |
| 3 vs 2 | capture | 95,802 | 46.9% | 78.4% | 91.9% |
| Combined | both | 1,286,894 | 42.5% | 75.8% | **91.3%** |

These are probabilities of **retaining a theoretical win for one move**. The recapture rule still turned 4.64% of wins into losses. The remaining 4.02% became draws. These diagrams sample distinct squares without replacement and assign each piece a type independently from NBRQK with replacement, allowing multiple kings. Samples can repeat. Human play and opening distributions differ.

[Eight rules and loss rates](choices.csv) · [Sampling code](choices.rs) · [Ranking code](policy.rs)

Both rules rank giving the opponent stalemate last. The recapture rule scores the worst reply after a forced offer. It ranks an immediate win highest, then freedom from compulsory captures, then other nonterminal moves. Fewer replies break ties. No-capture replies are left unexamined. The earlier 300,000-diagram pilot informed rule selection and is excluded here.

## Playing out a strategy

We sampled another 30,000 diagrams using a fresh seed, keeping 12,977 under the same filter. Each rule now chooses **one** move, breaking remaining ties by lowest source then destination square (a1 first, b1 second). Black branches over every defense. Each run has 12 half-moves and 4,096 recursive calls. A separate C++ square-array engine replayed every successful tree through terminal positions, rejecting cycles and missing replies. The search uses no table lookups after selecting the test cases.

| Verified strategy within budget | Fewest replies | With recapture check |
|---|---:|---:|
| 2 vs 2 | 3,489 / 4,696 | 4,008 / 4,696 |
| 2 vs 3 | 3,253 / 4,240 | 3,827 / 4,240 |
| 3 vs 2 | 2,062 / 4,041 | 3,064 / 4,041 |
| Total | 8,804 (67.8%) | **10,899 (84.0%)** |

Both succeeded on 8,795, only the recapture rule on 2,104, only the simpler rule on nine. Neither finished a proof on 2,069. All starts were tablebase wins. A miss says nothing about whether that rule eventually wins with a bigger budget. This measures coverage at equal search limits, without a time comparison. The recapture check has extra work per move.

[Replay counts](trial.csv) · [Compressed strategies and misses](trial.tsv.gz) · [Independent verifier](policy.cpp)

Run from the repository root with C++23, Rust 1.97 and the locked dependencies.

```sh
bash bench/minimum/play.sh
# For full regeneration, populate the 1,260 public tables first.
bash bench/cross-check/fetch.sh
bash bench/minimum/play.sh full
```

The first command also verifies the original archive and regenerates the CSV and PGN. Trial rows contain material, zero-based draw index, rule, FEN and JSON tree or a dash for a miss.
