# Experiments and evidence

[1.c4 • Rebuilding White strategies after a piece moves](displacement/) compares exact reuse, piece relocation and forced paths to shared positions.

For the original four-piece benchmark, see [CPU and CUDA across 295 material classes](FOUR.md). For the research summaries, start with the [papers](../papers/).

## Opening proofs

| Question | Experiment | Supporting material |
|---|---|---|
| What should a player study first? | [Opening frequency and wins](../papers/how-to-statistically-win-at-antichess.md) | [Lichess holdout](pareto/) · [Field guide](../book/) |
| What is proved after 1.c4? | [All 20 first replies](c4root/) | [Certificates and trials](c4root/plus/) |
| Can 1...b5 refute 1.c4? | [Swiss opening](openhunt/) and [5.Qc2](qc/) | [Qxa2 branch](swiss/), [Qxd2 branch](qxd2/), [alternative defenses](swiss-white/) |
| Which deeper lines are covered? | [Knight sacrifice](knight/) and [bishop line](bishop/) | [Knight results](knight/results/) and [bishop manifest](bishop/certificates.tsv) |
| Which other openings are open? | [Survey and classification](OPEN-QUESTIONS.md) and [prior work](PRIOR-NEXT.md) | [Six opening searches](ROUND3.md) and [four additional openings](fourpaths/) |
| Can we reuse proofs? | [Layered search](frontier/LAYERS.md), [splitting](frontier/ADAPTIVE.md) and [proof compression](hard-search/STRATEGY.md) | [Opening positions](frontier/), [stress tests](hard-search/) |
| Can learning improve search? | [Endgame prediction](../papers/neural.md) | [Move ordering](guidance/), [proof scheduling](learn-cost/) |
| Can we certify a draw? | [Bishop underpromotion](fortress/) | [Independent bounds](draw-study/) |
| Can a short proof teach a tactic? | [Proof minimization](minimum/) and [last-queen theorem](lastman/) | [Playable study](minimum/study.html) and [lessons](minimum/PLAY.md) |

## CPU, CUDA and hybrid performance

| Workload | Read first | Earlier comparisons |
|---|---|---|
| Time to a verified proof | [Proof search and scheduling](PRESSURE.md) | [Single roots](OPENINGS.md), [priority](PRIORITY.md) and [queues](QUEUE.md) |
| Independent positions | [Batched search](BATCH.md) | [Paired frontier trials](frontier/MATCH.md) |
| Table generation | [Four-piece census](FOUR.md) | [Five-piece classes](five/) and [hardware profile](PROFILE.md) |

## Exact endings

- [Four-piece tables and checksums](../data/FOUR.md) and [distance under move limits](endgame-study/).
- [Repeated pieces](seven/), [eight-piece extension](seven/EIGHT.md) and [pawn promotions](pawn/).
- [Five-piece tempo study](tempo-next/) and [independent promotion check](cross-check/PROMOTIONS.md).

## Reproducing a result

Run commands from the repository root unless a study says otherwise. Each directory keeps its original programs next to its results. The shell scripts here also serve as experiment records. A full run can take hours and overwrite generated measurements. Start with the [verification instructions](../CONTRIBUTING.md) to check saved results.

Campaign notes are snapshots. In particular, [interim findings](INTERIM.md), [campaign conclusions](FINAL.md), [round two](ROUND2.md) and [round three](ROUND3.md) describe different budgets and stages. Use the cited dataset when comparing counts.
