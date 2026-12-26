# What winning most games means

Here a win counts as one and a draw or loss counts as zero. A close game means the players started within 50 rating points. The following are November results.

## Playing White

White won **22,689 of 42,793 games (53.0%)** with 1.e3. With other first moves White won 48.3%. Below 1500 the rates were 57.1% and 46.8%. Among White players rated at least 2000, they were 51.6% and 51.4%.

## Playing Black

The three responses from the drills, d4 met by e5, d3 by g5 and e4 by b5, won **2,202 of 3,469 games (63.5%)**. Other replies against those same starts won 53.0%. But those starts accounted for only 10.4% of all eligible November games.

> The three Black drills are good practice. They cannot carry a repertoire by themselves. Your opponent decides whether you get to use them.

---
# Test the advice against itself

The four most frequent positions are worth knowing. Did copying the popular move in each win more games?

Among close opponents, Black won **50.0%** with the four study replies and **44.1%** with alternatives. White won **50.6%** with the four study moves after 1.e3 and **54.4%** with alternatives.

There is a catch. White had to play 2.Bxb5 in 26,864 of the 32,863 study-move games. The alternative group never faced that position. Comparing those two totals mixes different opponents and openings.

## Compare players with themselves

We also looked at 2,679 accounts that tried both 1.e3 and other White starts against close opponents. Giving each account equal weight, their win rates averaged 48.5% with e3 and 46.8% otherwise.

That smaller difference is encouraging but uncertain. Different opponents, time controls, practice and deliberate move choices all remain possible explanations. We haven’t measured what happens when a reader learns this book.

---
# Your next seven sessions

Set a timer for ten minutes. If you finish early, play the position from the other side.

1. **Day one.** Set up 1.e3 b5 2.Bxb5. Practice recognizing the next capture after ...Ba6, ...e6 and ...Bb7.
2. **Day two.** Find all five captures after ...Qxd2. Repeat until you remember the distant bishop.
3. **Day three.** Test the a6 offer against ...e6, ...c5 and ...e5.
4. **Day four.** Play the forced queen offer against both d-pawn moves. Finish with the three single steps.
5. **Day five.** Defend against 1.d4. Play both capture orders from memory.
6. **Day six.** Alternate 1.d3 and 1.e4. Say “bishop” or “knight” before you move.
7. **Day seven.** Review your games. Make one card for the first capture you missed most often.

> Track mistakes per opportunity as well as wins. A line you never reach cannot repay an hour of study.

---
# Where the numbers came from

Antichess Lab · First edition · December 2026

We used the [Lichess rated antichess archives](https://database.lichess.org/#variants). September and October supplied 798,002 eligible games. We ranked starts by frequency and picked the most common response among movers rated at least 2000. We tested those choices on 420,442 November games, including 99,494 close games.

We excluded BOT titles, custom setups, incomplete opening pairs, unknown results and missing ratings. All speeds were included. To compare second White moves we required that White actually played one. The deeper 1.e3 b5 examples are follow-up exercises selected after the opening analysis.

## Read and reproduce

The [research paper](https://github.com/vdeturckheim/antichess-lab/blob/main/papers/how-to-statistically-win-at-antichess.md) links the [counts and C++ analysis](https://github.com/vdeturckheim/antichess-lab/tree/main/bench/pareto). The [script census](https://github.com/vdeturckheim/antichess-lab/blob/main/papers/scripts.md) supplies the exercises. [Watkins’s solution](https://doi.org/10.3233/ICG-170017) establishes that White can win with 1.e3 under perfect play. The drills here cover only part of that strategy space.
