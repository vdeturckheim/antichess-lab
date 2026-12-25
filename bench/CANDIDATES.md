# What might be new?

The most promising contributions are precise claims that can be tested
without trusting a large opening search. We have not established
historical priority for any of them. The [registry](OPEN-QUESTIONS.md)
records the pre-search classification. The [follow-up audit](EXTENDED-AUDIT.md)
documents public overlap.

## 1. Minimum opposition for arbitrary winning promotion sets

In unclocked antichess, let Black have only a pawn and White have only
non-pawns. Require Black to move and have exactly the five straight
promotions. For **every subset** of the five promotion types, some
diagram makes exactly that subset win. The minimum number of White
pieces is one for 14 subsets, two for 14 and three for four.
For example, making exactly knight and queen win takes at least three
White pieces. We found 436 such diagrams with three.

This [classification](pawn/masks/) is directly reproducible from Atlas
and from Syzygy. The independent enumeration checks each of 175,109,550
promotion outcomes. [Beasley](cross-check/PROMOTIONS.md) studied single
winning promotions decades ago. The research claim is the complete
subset classification with tight material bounds.

## 2. A draw clock separates optimal distance from local move choice

For pawnless antichess through five pieces, start with no prior
repetitions and a fresh clock. At L consecutive quiet plies the game
draws. Capturing on ply L resets the clock in time.

* L = 144 first preserves all unclocked results and optimal distances.
* L = 152 first lets a winner always choose a locally fastest move and
  still force a win, provided ties are broken correctly.
* L = 162 first makes every such tie choice safe.

The [proof and explicit fork](endgame-study/THRESHOLDS.md) show how
to test this distinction. In the fork the only move meeting both
deadlines takes 50 plies by the unclocked table. A 38-ply alternative
fails. At the ordinary 100-ply limit, checking just the first reset
misses **56,237,004** of the [56,285,028 new draws](endgame-study/LIMITS.md).

[Watkins, section 3.4](https://magma.maths.usyd.edu.au/~watkins/papers/LCsolved.pdf#page=5)
reports endgame lengths under a conversion metric. Conversion and
termination are different events. [Public tablebases](https://tablebase.lichess.ovh/tables/antichess/)
also establish much earlier outcome and zeroing-distance coverage.
The question here varies the clock and quantifies over strategies.

## 3. Exhaustive counts beyond the public probes

[Seven-piece](seven/PRIOR.md) coverage includes public answers to
individual positions. The [eight-piece probes](seven/EIGHT-PRIOR.md)
returned unknown on all 25 quiet examples. The
[exhaustive tables](seven/EIGHT.md) quantify the full material families,
subject to their stated restrictions. These are coverage results.
No inference about unpublished tables follows from a missing endpoint
answer.

## What we would not announce as a discovery

* Three [known opening losses](hard-search/) were reproduced.
* [594 continuation proofs](frontier/) exclude moves under openings
  marked with question marks. None of these exclusions settles the
  corresponding named root by itself.
* A [shorter strategy](minimum/) is an improvement under a specific
  cost model. DAG states, expanded strategy nodes and positions indexed
  by a public explorer are different measurements.
