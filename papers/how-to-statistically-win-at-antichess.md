# How to Statistically Win at Antichess

You have ten minutes to practice. Should you spend them on a line you see every week or a guaranteed win you see once a year? **Use game frequency to pick the positions to study. Use verified play to learn what to do when they appear.** The two rankings can disagree.

Start with a rule that changes how you calculate. If you can capture, you must. If you can capture two ways, you choose. Kings can be taken like any other piece. You win when your turn begins with no pieces or no legal move. Before you offer anything, count **all** the captures your opponent would have, including those on the other side of the board.

## What four positions buy you

In November 2026, four of White’s 20 first moves accounted for **304,725 of 420,442 games (72.5%)** in our Lichess sample. If you play 1.e3 as White, four of Black’s 20 replies accounted for **152,857 of 184,100 games (83.0%)**. That is the useful part of the Pareto principle here. A short practice list reaches a large fraction of games. It gets you to your first response, with the rest of the game still to play.

We chose the four positions on each side by frequency in September and October, before looking at November results. In each position we picked the most popular reply among players rated at least 2000 on move. The table shows [November opportunities](../bench/pareto/coverage.csv) at all ratings. The last two columns show [outright wins](../bench/pareto/rates.csv) for the side studying the move, limited to games with a pregame rating difference of at most 50 points. Draws stay in the denominator. White’s second move must be present to compare White replies.

| You play | Position | Study move | Opportunities | Wins with move | Wins with alternatives |
|---|---|---|---:|---:|---:|
| Black | 1.e3 | 1...b5 | 184,100 | 49.5% | 37.2% |
| Black | 1.g3 | 1...g6 | 60,139 | 47.8% | 46.9% |
| Black | 1.b3 | 1...b6 | 32,124 | 47.5% | 45.8% |
| Black | 1.e4 | 1...b5 | 28,362 | 65.3% | 54.6% |
| White | 1.e3 b5 | 2.Bxb5 | 117,438 | 48.6% | Compulsory |
| White | 1.e3 e6 | 2.Ba6 | 21,255 | 56.5% | 53.5% |
| White | 1.e3 c5 | 2.Ba6 | 8,428 | 60.6% | 54.1% |
| White | 1.e3 e5 | 2.Ba6 | 5,736 | 70.9% | 58.7% |

**Study 1.e3 b5 2.Bxb5 from both sides.** This single start reached nearly two thirds of 1.e3 games. White has no choice on move two. Spend your time on what Black can do next. For White’s three other positions above, test the same bishop offer on a6. For Black, try meeting each flank pawn opening with its mirror, and save extra practice time for the verified 1.e4 b5 strategy below.

### Why the averages can mislead

White’s study move had a higher observed win rate in **each** of the three positions with a choice. Yet across all four positions the study moves scored **50.6%** (16,643/32,863), below the alternatives’ **54.4%** (1,208/2,219). The compulsory capture alone contributed 26,864 games to the first group and zero to the second. Compare moves **in the same position** before drawing a lesson from the total.

In the same rating window, White won **53.0%** after 1.e3 versus **48.3%** with other starts. Black’s four study replies together scored **50.0%** versus **44.1%**. In a [second comparison](../bench/pareto/paired.csv), we gave equal weight to each account that tried both options. The corresponding gaps shrank to **+1.7 percentage points** for 1.e3 (2,679 accounts) and **+1.4** for Black’s set (3,179 accounts). Even one account can face different opponents, time controls and positions across games. These observations cannot tell you how much your own results will change.

## What to learn as White

The rare opportunity is worth understanding too. Open **1.e3**. [Watkins proved a win](https://doi.org/10.3233/ICG-170017) with perfect play. Your first exercise covers exactly two replies, **1...d5 and 1...d6**. Both open the diagonal from c8 to g4. Both let you give away all 16 pieces with the very same moves. After you play 2.Qg4 and keep to the script, Black has exactly one legal move on every turn.

```text
 2.Qg4 Bxg4   3.Kd1 Bxd1   4.a4 Bxc2    5.Na3 Bxa4
 6.b3 Bxb3    7.Nc2 Bxc2   8.Rxa7 Rxa7  9.Bd3 Bxd3
10.Ne2 Bxe2  11.Rf1 Bxf1  12.f3 Bxg2   13.d3 Bxf3
14.Ba3 Rxa3  15.h3 Rxd3   16.h4 Rxe3   17.h5 Bxh5
```

Cover the moves and try to reconstruct the line from three cues.

1. **Bring the bishop to c2 twice.** It takes your queen and king, then your c-pawn. Your a-pawn draws it away. Feed it the b-pawn and the knight that went from b1 to a3 to c2.
2. **Get a Black rook onto a7.** You must take the pawn there. After the recapture, offer your bishop, knight and rook on d3, e2 and f1. Play f3, then d3. Watch which pawns disappear.
3. **Bring the rook down to a3.** Offer your last bishop there. Walk the h-pawn one square at a time as the rook takes d3 and e3. The bishop takes h5.

Why play **15.h3** when **15.h4** is available? Try 15.h4 Rxd3 16.h5. Suddenly Black can choose between 16...Rxe3 and 16...Bxh5. The slower start gives the rook two turns to remove the central pawns before the bishop takes your last piece. The [paired search](../human/scripts.csv) found other winning sequences too.

Of the 16 White turns shown, 8.Rxa7 and 17.h5 are compulsory. That leaves 14 choices to practice. With any other Black first move, stop and recalculate. The [opening census](scripts.md) rules out a win that keeps Black down to one legal reply throughout the rest of those games. A winning strategy can still handle multiple replies.

How often can you use this? The two replies appeared in **6,297 of 184,100** November games starting 1.e3 (3.4%). Among close opponents with a recorded White reply, 2.Qg4 scored 119 wins in 145 games (82.1%) versus 1,148 in 1,479 (77.6%) with alternatives. Across the 39 accounts that tried both, the mean difference was **−0.5 percentage points**. We observed zero complete matches to the exact sequence above. The proof establishes what happens if you play the whole line. The game records say little about learning it.

## What to learn as Black

Start with **1.d4 e5 2.dxe5 Qg5** if you want the smallest complete set of decisions among the [seven strategies measured](../human/ranking.csv). The pawn capture is compulsory. Now White has two legal captures. Can you answer both?

```text
3.Qxd7 Bxd7  4.Bxg5 Kd8   5.Bxd8 Nc6
3.Bxg5 Kd8   4.Qxd7 Bxd7  5.Bxd8 Nc6
3.Bxg5 Kd8   4.Bxd8 Nc6
```

In this position, answer **Qxd7 with Bxd7**, **Bxg5 with Kd8** and **Bxd8 with Nc6**. The first two lines reach the same board. In the third, White still has a queen and can play 5.Qxd7 or 5.Bxc7. The [full strategy](../human/proofs/d4.json.gz) covers both. Learning these first moves alone leaves later decisions untrained.

Two more positions make good paired exercises. Hide Black's moves and name the piece you want to activate.

| White starts | First few moves of a verified answer | What to remember |
|---|---|---|
| 1.d3 | 1...g5 2.Bxg5 Bg7 3.Bxe7 Bxb2 4.Bxd8 Bxa1 | Your bishop travels from f8 to g7 to b2 to a1. |
| 1.e4 | 1...b5 2.Bxb5 Nf6 3.Bxd7 Nxe4 4.Bxe8 Nxf2 | Your knight takes e4, then f2. It takes f2 even if White chooses 4.Bxc8. |

Black needs a branching repertoire. In the [exhaustive search](../human/forced.csv) no Black response to any first move could win while giving White just one legal move every turn. These three complete strategies each win from the specified White start if you follow every branch.

| Black response | Distinct decisions | Most in one game | Opportunities | Wins with move vs alternatives, rating gap ≤50 |
|---|---:|---:|---:|---:|
| 1.d4 e5 | 30 | 13 | 7,318 | 64.7% vs 54.4% |
| 1.d3 g5 | 97 | 16 | 8,129 | 59.6% vs 42.0% |
| 1.e4 b5 | 99 | 15 | 28,362 | 65.3% vs 54.6% |

For a short first exercise, pick d4. For frequent practice, pick e4. It appeared almost four times as often as d4 and takes only two more decisions in the longest sequence of choices. All three starts together account for **43,809 of 420,442 games (10.4%)**. The observed rates track the first Black reply alone.

A decision counts a position and its recorded answer once, even when several move orders reach it. Compulsory turns cost zero. These are counts for [particular proofs](../human/README.md), with no claim of optimality or measured human learning time.

## Run the drills

From the repository root, with Bash, a C++23 compiler and gzip, run one exercise at a time.

```sh
bash human/pair.sh drill
bash human/drill.sh d4
bash human/drill.sh d3
bash human/drill.sh e4
```

Enter moves such as `d1g4` or `e7e5`. Type `?` for the recorded move or `q` to quit. The [trainer](../human/study.cpp) checks agreement with one strategy. Another answer may also win. When you miss a move, replay from one turn earlier and name every capture the opponent could make after your proposed move.

For your next games, keep two tallies per color. How often did a position you studied appear? When it appeared, how often could you follow the line to the end or through the first branch you had practiced? The first tally tells you where to spend study time. The second tells you what to drill again.

## Read and reproduce

The [illustrated book](../book/) includes board exercises and solutions. The [proof study](scripts.md) explains how we searched and checked the strategies.

We used the September–November 2026 rated antichess archives from the [Lichess database](https://database.lichess.org/#variant_games). We kept finished, standard-start games with at least two plies and no BOT accounts. The [selection counts](../bench/pareto/flow.csv) give 798,002 training games and 420,442 held-out games. To reproduce the analysis, put the three compressed files listed in [SHA256SUMS](../bench/pareto/SHA256SUMS) in a fresh directory and run [run.sh](../bench/pareto/run.sh) from that directory using its absolute path. The [C++ analysis](../bench/pareto/study.cpp) reports full script matches separately on standard error.

## Follow-up for the second edition

How long does a fixed list of exact lines stay useful? We ranked SAN sequences separately at each depth in September and October, then counted matches among closely rated November games that reached that depth.

| Full moves played | Top 100 matches | Games reaching depth | Coverage |
|---|---:|---:|---:|
| 1 | 91,917 | 99,494 | 92.4% |
| 2 | 61,164 | 98,902 | 61.8% |
| 3 | 40,951 | 98,470 | 41.6% |
| 4 | 26,402 | 98,099 | 26.9% |
| 5 | 16,525 | 97,697 | 16.9% |

At five moves each, 21,665 sequences counted by game were absent from training. This measures exact game histories across both players’ choices. A personal repertoire fixes some of those choices and can reuse identical boards reached in different orders. The [full counts](../bench/pareto/breadth.csv) and [next moves](../bench/pareto/branches.csv) are exploratory. The [second edition](../book/) uses these results to allocate practice between opening recall and calculation.
