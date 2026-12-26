# Antichess Lab working papers

These papers report experiments and proofs from this repository. They have not been peer reviewed. Each links to evidence and reproduction instructions. A verified strategy can depend on external tablebases. A failed search leaves the result unknown.

## Openings and tactics

| Paper | Main result | Evidence |
|---|---|---|
| [How to Statistically Win at Antichess](how-to-statistically-win-at-antichess.md) | Four cards reached 83.0% of games after 1.e3 and 72.5% of White starts in a month held out for testing. | [Ebook](../book/) · [Lichess analysis](../bench/pareto/) |
| [What can a human memorize?](scripts.md) | White can force every subsequent Black move after 11 of 400 opening pairs. One script works against both 1.e3 d5 and 1.e3 d6. | [Census and drills](../human/) |
| [Last queens and bishop draws](geometry.md) | Four squares guarantee an immediate queen offer under pawnless conditions. Bishop promotion saves a separate family of positions. | [Queen census](../bench/lastman/) · [183 draws](../bench/fortress/) |
| [What would settle 1.c4?](c4.md) | White has verified strategies against four of 20 first replies. The opening remains unresolved here. | [First replies](../bench/c4root/plus/) |
| [1.c4 campaign, 25 December](c4-campaign.md) | A White strategy closes 5...Qxa2. A promising rook sacrifice loses. | [Campaign evidence](../proving-c4/) |
| [The 11...Kd8 defense, 26 December](kd8.md) | 12.Kc2 loses, 12.e4 allows Black to hold and 12.Kd1 covers 20 of 22 replies. | [Certificates](../proving-c4/kd8/) |

## Proof search and exact endgames

| Paper | Main result | Evidence |
|---|---|---|
| [CPU, CUDA and hybrid search](architectures.md) | CPU won the measured single-root comparisons. CUDA excelled at exhaustive table generation. | [Benchmarks](../bench/PRESSURE.md) |
| [Proof size and verification time](proof-economics.md) | A 192-fold reduction in expanded nodes after 1.b4 translated to a small difference in replay time. | [Replay measurements](proof-economics.csv) · [Exact minima](../bench/hard-search/MINIMA.md) |
| [Scheduling and proof reuse](search-methods.md) | Different promotions can collapse into a single proof job after a compulsory capture. | [CUDA sample](../bench/c4gpu/leaves/) |
| [Learning from exact endgames](neural.md) | Transfer to larger boards weakens, particularly on draws. | [Training](../bench/neural/) · [Scheduling](../bench/learn-cost/) |
| [Fairy-Stockfish versus neural and plain ordering](fairy.md) | All methods verified the same 49 positions in the six-piece sample. Plain ordering finished fastest overall. | [Trial records](../bench/fairy/results/) |
| [Exact endgames](endgames.md) | The quiet clock changes outcomes, the quickest local move can fail and all 1,024 promotion patterns occur. | [Tables](../data/) · [Endgame studies](../bench/endgame-study/) |

## How to use the evidence

- The [methods log](methods-log.md) records what to try on a new opening and which comparisons need controls.
- The [experiment index](../bench/) includes individual studies and negative results. The [technical reference](reference.md) covers commands and historical experiments.
- The [open-question registry](../bench/OPEN-QUESTIONS.md) separates research targets from reproductions. See [verification guidance](../CONTRIBUTING.md) before running large experiments.
