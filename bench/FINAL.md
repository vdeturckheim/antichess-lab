# Antichess research campaign, 25 December 2026

[Follow-up results and player experiments](ROUND2.md)

We started at [97fbb21](https://github.com/vdeturckheim/antichess-lab/tree/97fbb21)
with [six hard regression openings](PRESSURE.md). The strongest
research results came from asking which promotions can win and how
draw rules affect optimal play. **No previously open named opening
was settled.** Historical priority for the results below is unconfirmed.

[Ranked registry](OPEN-QUESTIONS.md) · [Evidence review](EXTENDED-AUDIT.md)
· [Interim log](INTERIM.md) · [Candidate claims](CANDIDATES.md)

## Every winning subset of ten promotions is possible

Black has only one pawn. White has only non-pawns. Suppose Black can
promote by capturing on either side. For any choice of which of the
ten legal moves should win, **there is a diagram in which exactly those
moves win** under unclocked antichess. The remaining moves can draw
or lose. The classification is over diagrams, without requiring an
opening history.

| Minimum White men | Patterns distinguishing left and right | Up to swapping destinations |
|---:|---:|---:|
| 2 | 9 | 6 |
| 3 | 195 | 101 |
| 4 | 167 | 85 |
| 5 | 457 | 237 |
| 6 | 196 | 99 |
| Total | 1,024 | 528 |

With one White man the pawn cannot have two captures. The censuses
through five exclude every smaller realization. Targeted searches
found examples with six White pieces for the remaining patterns.
File reflection swaps the two
destinations. [All minimum examples](pawn/captures/ordered.csv) were
checked against public tables for all 10,240 legal moves. [The proof and code](pawn/captures/MIXED.md)
describe independent verification and draw handling. This classification
uses previously available outcomes. The claim concerns their joint
patterns and tight material bounds.

For example, take `8/8/8/RB6/8/8/2p5/1KNK1B2 b - - 0 1`.
On b1, bishop, rook and king win. On d1, knight, bishop and queen win.
This was the last pair found.

With the public input cache already in place, a single DGX Spark reran
`JOBS=14 bash bench/pawn/captures/discover.sh` in 246.54 seconds.
The script reproduced the mixed-material examples and strategy stream
byte for byte and checked all 10,240 promotion choices. This timing
excludes the exploratory searches, exhaustive lower bounds and the
separate verification against 106 Atlas tables.

## Results worth independently reproducing

1. **All 32 sets of winning straight promotions occur.** Against a lone
   Black pawn, 14 subsets first occur with one White non-pawn, 14 with
   two, and four with three. [Examples and two enumerators](pawn/masks/)
   give the minimum for each subset. Prior studies include
   [Beasley's promotion problems](cross-check/PROMOTIONS.md).
   When losses and draws are distinguished, we counted [185 of 243
   patterns](pawn/masks/FOUR.md) with up to four White pieces. The
   four-worker recount agreed on all 9,674 nonempty material and outcome
   bins across 2,515,971,910 diagrams.
   With two capture destinations, [one diagram and its reflection](pawn/captures/TEN.md)
   allow all ten promotions to win with neither destination immediately
   attacked. The enumeration covers 674,812,500 diagrams with five White
   non-pawns. Fewer than five never suffice.
2. **Following a shortest win can forfeit the win under a clock.** In [all pawnless
   endings through five pieces](endgame-study/THRESHOLDS.md), 144 quiet
   plies preserve both outcomes and optimal distances from a fresh clock.
   Requiring the winner to choose a locally fastest unclocked move at
   every step raises the threshold to 152 with favorable tie-breaking,
   or 162 with arbitrary ties. At 100, [56,285,028](endgame-study/LIMITS.md)
   wins become draws. In the narrower [identical pieces against one](endgame-study/homogeneous/)
   family through eight men, the thresholds are 76, 88 and 96.
   [Three kings against one](endgame-study/homogeneous/SHARP.md) already
   show why 75 fails.
3. **A provably minimal 23-node stalemate strategy** follows
   1.e3 e6 2.Ba6 Nxa6 3.b4 Bxb4 4.Nh3 Bxd2 5.Nxd2 g6.
   [Exhaustive minimization](minimum/) reduced 74 of 77 selected trees,
   from 2,390 to 2,150 nodes in total. The position was known. The bound
   counts every occurrence and includes terminals. We also certified
   [183 draws](fortress/) in a different opening family.
4. **One drawing cycle up to symmetry** accounts for all 80 draws
   with seven rooks against a king. All 1,552 departures lose.
   The [203 KiB certificate](seven/rare/) proves the draws without
   table access. One to six rooks against a king have no draws.
   At the only two straight promotion parents that enter the draw
   via king promotion, bishop and queen win, knight and rook lose.

These are antichess results. Capture is compulsory, including en passant
when available. Kings are ordinary, promoting to king is legal, and
stalemate wins for the player unable to move. The table counts include
turn and all placements in the named material orientation, even if a
diagram cannot arise from the opening array. Unless a clock is explicitly
specified, infinite play draws. The clock studies assume no prior history.
Independent verifiers reject circular finite strategies. No failed search
or missing database record counts as a draw.

## Endgames and overlap

* [All 875 five-man pawnless classes](five/) cover 714,798,000,000
  positions. The maximum distance to termination is 176 plies in NKKvRK.
  We checked the full ranks by forward moves and separately followed
  maximum lines with [public tablebases](cross-check/). A line probes
  only a sample of the whole table. [Watkins](https://magma.maths.usyd.edu.au/~watkins/papers/LCsolved.pdf#page=5)
  also studied distance to conversion, which can stop earlier.
* The [seven-man](seven/) and [eight-man](seven/EIGHT.md) pawnless
  layers cover 217,425,667,200 and 1,770,466,147,200 positions respectively
  across 25 classes each. For the 25 quiet eight-man examples where
  [public probes](seven/EIGHT-PRIOR.md) returned unknown, White wins 22,
  draws one and loses two. [Independent replay](seven/certs/) checks
  the decisive strategies. These are public coverage gaps. Someone
  else may already have computed the answers.
* [Seven identical White men against a Black pawn](pawn/EIGHT.md)
  add five eight-piece classes and 265,569,922,080 positions. The
  [smaller layers](pawn/) cover 36,293,644,800. A compact boundary
  made all five eight-piece promotion destinations fit together in
  unified memory. No draws occurred against rooks or queens.
  All 1,490 promotions in the 296 representative diagrams passed
  [independent replay](cross-check/PROMOTIONS.md#eight-man-extension).
  The underlying prefix proofs include 5,609,224 state visits. This
  verifies the witnesses. A second full bin enumeration remains open.

Counts from different studies overlap. In particular, promotion analyses
reuse the same endgame tables. Adding the headline numbers would double
count positions.

## Opening search

[Watkins proved 1.e3](https://doi.org/10.3233/ICG-170017). Our
[regression searches](hard-search/) reconstructed the known losses
1.Nf3, 1.f4 and 1.h4 from scratch in 41.57, 109.16 and 244.69 seconds
on a Spark CPU, including internal independent verification. These
were individual observations under varying load. Standalone replay
and writes came afterwards.

The fourth reproduction, [1.b4](hard-search/FOCUS.md), used opening hints,
endgame lookups and 45,390 recorded trials. The initial complete proof
has 6,580,883 exact states. [Optimization](hard-search/TRADEOFFS.md)
reduced expanded size from 107,429,241,586,431 to 558,846,056,518 nodes
in the archived tree-focused version. Another archive needs just
2,699,141 distinct Black choices. These are improvements over our own
certificates. The public explorer indexes positions differently.
**Four of the six known losses were reproduced.** Our [1.h3 and 1.c3
searches](hard-search/FOURTH.md) remain incomplete.

Separately, for 131 named lines with question marks, we deduplicated
to 102 FENs and then 1,212 immediate children. [594 certified next-player
wins](frontier/) exclude individual moves and leave 618 unknown.
A certificate for a descendant does not fix the value of the parent.

## Where CUDA paid off

| Workload | Evidence | Recommendation |
|---|---|---|
| Dense five-piece retrograde | [Four classes](five/), 1.39–1.61× end-to-end speedup | Use CUDA where ranks fit |
| Repeated pieces through seven | [Four families](seven/MATCH.md), 1.45–2.05× over 20 CPU threads, byte-identical ranks | Generate predecessors on the device |
| Opening DFPN | [446 matched children](frontier/MATCH.md), same 143 verified by weighted CPU routing in 866 ms and hybrid in 1,016 ms | Prioritize CPU ordering and shared proofs |
| Harder replies | GPU material weighting found 79 of 95, CPU found 78. At 30M slots all five methods failed on all 68 selected difficult inputs | Retain GPU search for complementary coverage |

Batch times include unresolved attempts. They cannot be interpreted as
individual proof latencies. The [baseline](PRESSURE.md) and matched
runs use different search budgets. None of these experiments proves a
universal CPU or GPU advantage.

## Resources and reproduction

The campaign ran for about three and a half hours. One ASUS GX10 and
three DGX Sparks were inventoried before use. Each
had a GB10 with 20 CPU cores and about 123 GiB visible unified memory.
A local ARM workstation initially ran additional CPU searches, census
work and verification. The final promotion recount, later searches and
checks ran remotely after an explicit request to stop local compute.
The interrupted local recount supplied no checkpoints. No model
service required pausing. Workers used separate queues and retained
completed classes or position records to resume interrupted searches.
Memory and disk checks constrained the largest jobs.

The [five-piece jobs](five/results/jobs.csv) took 2,635 GPU seconds and
8,329 CPU verification seconds combined. The [eight-piece pawnless jobs](seven/large/jobs.csv)
took 7,157 and 2,085 seconds respectively. These sums are elapsed times
per phase across concurrent jobs, excluding much of the staging and
compression. They are neither wall time for the campaign nor CPU core
seconds. We did not collect reliable energy measurements. The matched
opening harness reserved up to 45.6 GB for its main arrays. Host RSS
alone cannot account for managed device memory.

Use the linked study directories for build flags, workloads, raw
measurements, hashes and replay commands. Regeneration of large tables
requires local storage. No third-party table files are bundled.

## What remains open

1. **Search for reachable examples.** The ten-promotion census proves
   diagram minima. Finding legal histories from the initial array, or
   excluding them, is a separate research question.
2. **Distinguish draws and losses on both squares.** Ten win bits give
   1,024 assignments. Ten three-valued outcomes give 59,049 prospective
   patterns. The straight-promotion results show how to begin testing
   which of those actually occur.
3. **Reproduce 1.h3 and 1.c3.** Reuse verified subgraphs with exact
   board and history checks. Keep those regression attempts separate
   from the [unsettled deviations](OPEN-QUESTIONS.md). Prioritize the
   [nearly closed reply sets](frontier/) for new opening coverage.
4. **Compare proof sizes on identical rules.** A future comparison to
   Watkins should first translate both proofs to the same treatment
   of forced moves, transpositions, tablebase leaves and draws. Our
   reduction is relative to our own initial 1.b4 proof.
