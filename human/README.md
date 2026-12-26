# Antichess openings you can practice

## White — one script against two defenses

Start with **1.e3**. [Watkins proved a win from this move](https://magma.maths.usyd.edu.au/~watkins/LOSING_CHESS/). Here we independently cover two of Black's 20 replies. If Black plays **1...d5 or 1...d6**, the following sequence works unchanged. After Black's first move, every Black reply is forced.

```text
 2.Qg4 Bxg4   3.Kd1 Bxd1   4.a4 Bxc2    5.Na3 Bxa4
 6.b3 Bxb3    7.Nc2 Bxc2   8.Rxa7 Rxa7  9.Bd3 Bxd3
10.Ne2 Bxe2  11.Rf1 Bxf1  12.f3 Bxg2   13.d3 Bxf3
14.Ba3 Rxa3  15.h3 Rxd3   16.h4 Rxe3   17.h5 Bxh5
```

Remember the three pieces doing the work.

1. Offer the queen and king to the c8 bishop. Use the a-pawn and the knight to bring that bishop back to c2.
2. Give the a-rook away on a7. Feed the bishop on d3, e2 and f1. Play f3 and d3 to clear the g- and f-pawns.
3. Offer the other bishop on a3 to bring the rook down. Walk the h-pawn three steps while the rook clears d3 and e3. The bishop takes the last pawn.

Black takes one White piece per turn for 16 turns. This is the minimum possible number of captures to remove the entire White army. Antichess also allows stalemate wins. We have not established a shortest win under that rule.

Run `bash human/pair.sh` to regenerate the [common line](line.txt) and check it from both boards. The [paired search](paired.cpp) keeps only identical White moves followed by the same single forced capture on both boards. A separate [replay](../tests/replay.cpp) checks all legal defenses at each step. A 33-node proof has 32 moves plus its root.

## Black — learn 1.d4 e5 first

After **1.d4 e5 2.dxe5 Qg5**, White has choices. Practice those branches with `bash human/drill.sh d4`. In these seven verified strategies the d4 response needs the fewest distinct decisions and the fewest decisions in the worst case.

| White | Black | Distinct decisions | Most decisions in one game |
|---|---|---:|---:|
| d4 | e5 | 30 | 13 |
| d3 | g5 | 97 | 16 |
| e4 | b5 | 99 | 15 |
| Nc3 | d5 | 34,160 | 27 |
| Nf3 | e5 | 63,184 | 30 |
| f4 | e5 | 89,567 | 25 |
| h4 | g5 | 222,425 | 32 |

These are memory estimates for specific strategies. They exclude turns with exactly one legal move. We count each distinct combination of board, side, en passant square and chosen move once. This treats a transposition with the same answer as one flashcard. It cannot measure how intuitive a sacrifice is. No human participants were tested. Black cannot demand that White start with d4.

## Practice and reproduce

Use Bash, a C++23 compiler and gzip from the repository root. Uppercase pieces are White. Enter coordinate moves such as `d1g4`, type `?` for the answer or `q` to quit. The trainer scores agreement with one verified strategy. Other moves may also win.

```sh
bash human/pair.sh drill
bash human/drill.sh d4   # also d3 or e4
bash human/rank.sh | diff -u human/ranking.csv -
```

For d4, d3 and e4 we varied DFPN's internal move order across 4,096 seeds per opening. We selected by distinct decisions, then maximum decisions, tree nodes and seed. The d4 baseline had 50 decisions in 208 nodes. The selected strategy uses 30 in 209 nodes. Reducing tree size alone misses this improvement. For the other four openings we scored existing certificates without retuning.

Run `bash human/portfolio.sh` to repeat the search. The script uses a temporary source copy. The [successful trials](results.csv.gz) give opening row in [the input](../tests/openings.fen), seed, reply, nodes, distinct decisions, maximum decisions and maximum plies. Library shuffle implementations may vary. The [selected certificates](proofs/) replay without recreating the search.

## Can Black force the whole game from the first reply?

**No, if “force” means leaving White exactly one legal move every turn.** We enumerated all 20 White starts. From each one, try every legal Black reply and keep going only if White has a single legal response. A terminal Black win would count as success. All 265 visited prefixes, including the 20 roots, ran out of qualifying continuations before any such win. Every forced White move was a capture. No repetition or clock cutoff was needed.

The longest runs are five forced White moves after 1.d3 or 1.e4. After 1.c4 or 1.d4 the upper bound is two. This limits the length of a completely scripted start. A single winning strategy can still handle several defenses by transposition or by following a common rule.

[Results and example lines](forced.csv) are reproducible with two move generators. The [enumerator](forced.cpp) checks the square-array and bitboard move sets at every visited board. Its safety guard aborts the run if exceeded.

```sh
c++ -O3 -std=c++23 human/forced.cpp -o build/forced
build/forced | diff -u human/forced.csv -
```
