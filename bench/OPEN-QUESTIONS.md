# Antichess research targets and evidence

Surveyed 25 December 2026. These are **pre-search** labels. An omitted
evaluation is a lead. A first-discovery claim requires a separate check
for earlier work on the exact position and its transpositions.

[Watkins proved 1.e3 wins for White](https://doi.org/10.3233/ICG-170017).
This settles the initial position. It leaves open the value of other
moves and what happens if White deviates later. [Beasley's contemporary
account](https://www.jsbeasley.co.uk/losinge3.htm) distinguishes the
stalemate conventions and describes the use of four-man endgame tables.
Here we use [Lichess antichess](https://lichess.org/variant/antichess).
Captures are compulsory, including en passant when available. Kings
are ordinary pieces, promotion can create a king, and a player wins
by running out of pieces or by having no legal move.

## Ranked questions

The ranking favors independently checkable progress per machine-hour.
A result on a child of an opening does not settle that opening.

| Rank | Question and evidence | First experiment | What would count |
|---|---|---|---|
| 1 | Can we settle named deviations carrying an explicit question mark in the [Opening Explorer](https://antichess.onrender.com/openings/)? | Screen the 131 move sequences below. Start with the longest exchanges, then search complete legal reply sets and lift proofs to parents. | A replayable certificate for a surveyed gap. Report unique positions and named lines separately. |
| 2 | How often does following an unclocked shortest win fail under a finite quiet-move allowance? [Atlas 2](../data/FOUR.md) identifies long quiet stretches. | For each clock value compare the shortest clock-safe finish with unrestricted distance. Test whether some, every or no choice among locally optimal moves still forces a win. Prioritize NBKvK and NKKvK. | Exhaustive counts with an explicit draw convention, independently checked transitions and concrete witnesses for each discrepancy. |
| 3 | What can we establish about the six first moves still marked unresolved in the [Solution Explorer](https://antichess.onrender.com/)? | Prioritize the narrow 1.c4 b5 and 1.Nh3 e6 branches below. Save proof fragments for every reply. | A full certificate for the requested root. Record new branch coverage separately if the parent remains unknown. |
| 4 | How short are optimal wins in five-piece antichess under the same rule set? | Start with a symmetric pawnless class such as NNNNvN, then a mixed class. Resolve captured subsets first. Compare outcome signs to existing tables with matching clock semantics. | An exact distance census, a proof of the maximum with optimal lines and a reproducible verifier. These material classes already have public outcome tables. |
| 5 | Can we reduce existing proofs? | Minimize maximum ply count and separately minimize stored strategy size on 1.Nc3 and 1.Nf3. | Beat a pinned baseline on the same unit, rules and endgame boundary. A shorter line alone does not improve the worst defense. |
| 6 | Can a different allocation of compute recover difficult known losses? | Reproduce the six [harder openings](../tests/harder.fen) after 1.Nc3. Compare shared verified subproofs to independent workers at equal total capacity. | Independently replayed proofs and time to verification. Classify them as reproductions. |

## Starting moves

The [solution index](https://antichess.onrender.com/) and
[named opening index](https://antichess.onrender.com/openings/)
agree on these six question marks at the root.

| Public status | White first moves |
|---|---|
| White win | e3 |
| Unresolved in the surveyed indexes | c4, Nh3, a4, g3, b3, g4 |
| Black win, already reproduced by this project | e4, d4, d3, Nc3 |
| Black win, six one-billion-slot regression targets | Nf3, f4, h4, b4, h3, c3 |
| Other listed Black wins | a3, f3, Na3 |

The solution index labels Na3 a loss with a question mark on its length.
It also uses partial counts for some lines. The [1.Nc3 certificate](PRESSURE.md)
counts all 119,483 tree nodes. The explorer's 66,017 position–move entries
measure something different. To compare strategy sizes, count winning
decisions under an agreed identity key and retain the full replay data.

### Narrow branches worth splitting across machines

* [1.c4](https://antichess.onrender.com/#pgn=c4) has seven replies shown
  with an unqualified question mark, c6, e6, c5, g6, b5, a6 and Nc6.
  The g5 row carries a loss label and a tentative length. Check it separately.
* [1.c4 b5 2.cxb5](https://antichess.onrender.com/#pgn=c4_b5_cxb5)
  leaves four question marks among twenty legal replies, Ba6, Na6, e6
  and d6. A single verified Black win would suffice to refute 1.c4,
  provided White's forced capture and the complete strategy are checked.
  Showing that White wins here requires accounting for all twenty replies.
* [1.Nh3 e6](https://antichess.onrender.com/#pgn=Nh3_e6) has question
  marks on Ng5, e3, d3, b3, g4, c4 and b4. A winning White reply would
  eliminate this particular refutation. A winning Black strategy has to
  cover all White moves, including the rows already labeled losses.
* The [other four unresolved starts](https://antichess.onrender.com/openings/)
  give 80 two-ply tests before exploring deeper. A missing move on a
  strategy page may simply be outside the published repertoire.

## How we identified public evaluation gaps

We read 334 entries from the CC0 [Lichess antichess opening dataset](https://huggingface.co/datasets/Lichess/antichess-chess-openings/tree/b1da9cfda4c815fd8b2f2905336c5ee5e4f38e9f).
Its result column has 123 White wins, 48 Black wins and 163 nulls.
All twenty first moves were null, including 1.e3. Twelve further nulls
were direct replies to 1.e3, already covered by the initial win.
The following filter recovers the remaining candidate set using the
[data file](https://huggingface.co/datasets/Lichess/antichess-chess-openings/resolve/b1da9cfda4c815fd8b2f2905336c5ee5e4f38e9f/data/train-00000-of-00001.parquet).

```sql
SELECT uci, pgn, epd
FROM read_parquet('train-00000-of-00001.parquet')
WHERE result IS NULL
  AND uci LIKE '% %'
  AND (uci NOT LIKE 'e2e3 %' OR uci LIKE '% % %')
ORDER BY length(uci) DESC, uci;
```

We inspected each final move's evaluation on its parent page in the
[Opening Explorer](https://antichess.onrender.com/openings/). All 131
had an explicit `?`. A dash or a missing row would not qualify.
The dataset and explorer share contributors and can share mistakes.
For example, the [Andrejić Defence](https://antichess.onrender.com/openings/#pgn=e3_b6_Qh5_c5_Qxh7_Rxh7_Bc4_Rxh2_Bxf7_Rxg2)
has a question mark there, while [Andrejić's table, entry 7.4](https://perpetualcheck.com/antichess/openings.php)
shows an equality sign attributed to 2006. Treat this as conflicting
evidence and check for a published proof before describing a discovery.

| Group | Named sequences | Distinct full FENs within group |
|---|---:|---:|
| Under c4, Nh3, a4, g3, b3, g4 | 51 | 38 |
| Under e3 or b4, from ply three | 79 | 65 |
| [1.c3 e6](https://antichess.onrender.com/openings/#pgn=c3) | 1 | 1 |
| Union after transpositions | 131 | 102 |

We reconstructed full FENs by playing the UCI moves from the initial
position with the square-array rules, recording the target of every
double push and the correct clocks. Two FENs occur in both large groups.
Ignoring everything but placement and turn would collapse these 102
records to 93. Compare legal en passant rights, the draw clock and path
history before reusing a proof across move orders. Replay at each prefix.

### Shortlist for deeper searches

| Line | Reason to prioritize |
|---|---|
| [Nilatac Attack, 8.Qxg8](https://antichess.onrender.com/openings/#pgn=e3_e6_b4_Bxb4_Qg4_Bxd2_Qxg7_Bxe3_Bxe3_c5_Bxc5_b6_Bxb6_Qxb6_Qxg8) and [Tabiya Attack, 8.Qxh7](https://antichess.onrender.com/openings/#pgn=e3_e6_b4_Bxb4_Qg4_Bxd2_Qxg7_Bxe3_Bxe3_c5_Bxc5_b6_Bxb6_Qxb6_Qxh7) | Two 15-ply endpoints after a shared sequence of exchanges. Both also arise via 1.b4. The [published winning choice](https://antichess.onrender.com/#pgn=e3_e6_b4_Bxb4_Qg4_Bxd2_Qxg7_Bxe3_Bxe3_c5_Bxc5_b6) is 7.Qxf7, leaving 7.Bxb6 outside that strategy. |
| [Sports Variation](https://antichess.onrender.com/openings/#pgn=Nh3_g5_Nxg5_Bg7_Nxh7_Bxb2_Bxb2_Rxh7_Bd4) and [Icelandic Variation](https://antichess.onrender.com/openings/#pgn=Nh3_g5_Nxg5_Bg7_Nxh7_Bxb2_Bxb2_Rxh7_Bf6_exf6_h3) | A common compulsory-capture sequence leads to different bishop decisions. Keep the alternatives separate. |
| [Hervetlse Race](https://antichess.onrender.com/openings/#pgn=g3_c5_d4_cxd4_Qxd4_g5_Bxg5_Qa5_Qxh8) | A nine-ply queen sortie under 1.g3. [Andrejić's list](https://perpetualcheck.com/antichess/openings.php) also marks the line unclear. |
| [Demon Defence](https://antichess.onrender.com/openings/#pgn=c4_b5_cxb5_d6) and [Swiss Defence](https://antichess.onrender.com/openings/#pgn=c4_b5_cxb5_e6) | Both appear among the four unresolved replies after the forced c-pawn capture. |

## Prior coverage of 173 next-ply strategies

This audit refers specifically to the [446-input children run](frontier/results/children/results.csv),
SHA-256 `90f78f66a776464a7da3788b8957baf071f29194afbe41e38f6f4f5012e71189`
for the results CSV. We reran `bash bench/frontier/replay.sh children`
on the [compressed proofs](frontier/results/children/proofs.tar.gz).
All 173 certificates verified as wins for the player to move, 138 for
White and 35 for Black. Each identifies a losing choice at its parent.
A complete parent loss still requires a winning reply to **every** move.

| Screen | Finding |
|---|---|
| Identity | 173 distinct full FENs, 163 distinct board placements with side to move. |
| Curated openings | No placement and turn matched any of the 620 nonempty UCI prefixes of the 334 Lichess entries, including the endpoints. |
| Published strategies | One transposition into the [1.a3 e6 solution](https://antichess.onrender.com/#pgn=a3_e6). The position after 1.b3 e6 2.a3 is also reached by 1.a3 e6 2.b3. |
| Previous project benchmarks | Thirteen other placements with matching turn had a verified result in earlier runs, including nine exact FEN matches. |
| Candidates left | 159 FENs representing 149 distinct placement and turn pairs absent from these checks. These are candidates for additional public strategy coverage. |

The last count deliberately excludes even approximate matches to earlier
data. It measures the limits of the survey. No conclusion about first
discovery follows from a missing index entry.

**Examples worth external review.** These lines reached relatively large
verified strategies outside the checked records. The final move is the
move being refuted. Node counts use the replayed tree, including repeated
subtrees. The key selects `<key>.json` in the archive.

| Moves | Winner | Nodes | UCI key |
|---|---|---:|---|
| 1.g3 c5 2.Na3 | Black | 320,088 | `g2g3c7c5b1a3` |
| 1.b3 e6 2.h4 | Black | 252,892 | `b2b3e7e6h2h4` |
| 1.c4 b5 2.cxb5 d6 3.h3 | Black | 187,721 | `c2c4b7b5c4b5d7d6h2h3` |
| 1.g3 Nh6 2.Nh3 d6 3.Ng5 f6 | White | 110,741 | `g2g3g8h6g1h3d7d6h3g5f7f6` |

### Audit method and limits

1. Join verified keys to the [input FENs](frontier/results/children/input.tsv).
   For a broad overlap check compare piece placement and side only.
   This deliberately groups some positions with different clocks or en
   passant fields. Verify actual strategies against the full input.
2. For each key, split its moves by color and permute each side's own
   moves. Interleave from White, enforce compulsory captures at each ply
   with the [square-array move generator](../src/antichess.hpp), and retain
   sequences reaching the original placement and turn. This gave 914
   input–path pairs and 726 distinct legal paths. Follow shared prefixes
   once in the [Solution Explorer](https://antichess.onrender.com/), using
   the linked moves offered at each step. The only complete linked path
   found was 1.a3 e6 2.b3. For the 77 paths beginning 1.e3 we also
   followed [Watkins's Longest Games](https://antichess.onrender.com/watkins/)
   using its own links, with no complete match. This does not check all
   internal positions in the original Watkins binary.
3. In the [campaign archive](results/campaign.tar.gz) use the 12
   seeded 400-position samples and the scale and paired inputs. In the
   [weighted-search archive](results/pressure/raw.tar.gz) use the four
   seeded 400-position samples and 80-position follow-up. Include every
   trial with a decisive outcome, joining each outcome character to the
   corresponding input row. Also check the [third-ply series](queue.sh)
   with seed 1729, including [third-time.csv](results/third-time.csv).
   The thirteen placement-and-turn matches were after the following moves.

| Prefix | Matching continuations |
|---|---|
| 1.a4 e6 | 2.Nf3, 2.d3 |
| 1.b3 e6 | 2.Nf3, 2.d3, 2.d4, 2.g3 |
| 1.g3 c5 | 2.e3, 2.e4 |
| 1.g3 Nh6 2.b3 | 2...a5, 2...d5 |
| 1.g3 Nh6 2.c4 | 2...Na6 |
| 1.g4 g6 2.b3 | 2...e6, 2...Nc6 |

The move-order screen cannot find transpositions that require different
moves or a different path length. The earlier benchmark check covers
root results, leaving interior proof nodes unsearched. Private analyses,
unlinked evaluations, human game records and other strategy databases
can contain further overlaps. A win from a FEN assumes its stated clock
and a fresh history. Transferring the result into an existing game also
requires checking repetitions against the actual prefix.

## Endgame coverage and prior work

We counted material names in the public [Lichess file listings](https://tablebase.lichess.ovh/tables/antichess/).
The first two columns count one outcome file per material class. Matching
distance-to-zero files had the same counts. The final column counts
separate distance-to-win files. We did not download or validate the
contents of all these tables.

| Pieces | Pawnless WDL | With pawns WDL | All WDL | DTW files |
|---|---:|---:|---:|---:|
| 2 | 15 | 6 | 21 | 21 |
| 3 | 75 | 51 | 126 | 126 |
| 4 | 295 | 272 | 567 | 567 |
| 5 | 875 | 1,057 | 1,932 | 0 |
| 6 | 2,310 | 3,444 | 5,754 | 0 |

For a repeat count, group the stems by the number of piece letters
excluding `v`. Count `.stbw` and `.stbz` separately in [pawnless 2–5](https://tablebase.lichess.ovh/tables/antichess/2-3-4-5-pawnless/)
and [pawnless 6](https://tablebase.lichess.ovh/tables/antichess/6-pawnless/).
Count `.gtbw` and `.gtbz` in [giveaway 2–5](https://tablebase.lichess.ovh/tables/antichess/2-3-4-5-giveaway/)
and [giveaway 6](https://tablebase.lichess.ovh/tables/antichess/6-giveaway/).
Count `.an0` in the [DTW directory](https://tablebase.lichess.ovh/tables/antichess/antichess-tb/).
The [Lichess DTW probe](https://github.com/lichess-org/lila-tablebase/blob/66cf731a6cb9e39f039499a2c0aa2b3c05b7b24d/src/antichess_tb.rs#L32)
also explicitly stops above four pieces. This is a gap in that service's
DTW coverage. Private computations and other services may go further.

* **Rules and validation.** The [variant-tb giveaway documentation](https://github.com/fairy-stockfish/variant-tb/blob/9f61d2545144ff628eb958279965254f46bea0b2/docs/variants/giveaway.md)
  specifies a stalemate win and warns of a reconstruction failure for
  KBNvK and verification limitations for symmetric pawnful tables.
  This concerns the generator version cited here. It does not establish
  that a published table is wrong. Check stalemate semantics before
  using a file with a different variant name.
* **Distances.** [Frâncu's Colibri](https://catalin.francu.com/colibri/www/about.php)
  describes five-man conversion distances under joint rules, with scores
  clipped in three classes. [Tolius's antichess API](https://github.com/tolius/antichess-tb-api)
  returns signed plies to win plus a cursed-win or blessed-loss flag.
  The [newer variant API](https://github.com/tolius/variant-tb-api)
  documents compressed distance-to-win and reduced zeroing information.
  Neither interface describes an exhaustive count of clock-safe choices
  among equally fast moves.
* **Clock sensitivity.** Clock-constrained finish times and policy choice
  have a history in ordinary chess. See [Tamplin and Haworth](https://centaur.reading.ac.uk/4547/1/2003d_ACG10_TH_Chess_Endgames_-_Data_and_Strategy.pdf)
  and the [DTM50 examples in Chess Endgame News](https://centaur.reading.ac.uk/37158/3/CEN_37-1.pdf).
  State explicitly whether a draw occurs automatically on quiet ply 100
  or can be claimed by announcing a move, and which condition takes
  precedence when the same ply ends the game. A proof with conservative
  clock rejection can establish a win but its rejection cannot prove a draw.

## Existing solvers and verification

* The [Watkins tree server](https://github.com/niklasf/antichess-tree-server)
  memory maps roughly 4.5 GB of decompressed proof data. It follows a
  strategy from the initial position using a move sequence. An absent
  sequence can mean an earlier winning-side deviation.
* [Solver](https://github.com/tolius/solver/tree/04f84f7626982a93ba648899fe62d6278a30ac3f)
  gives priority to winning length. Its [Fairy-Stockfish fork](https://github.com/tolius/fairy-stockfish-egtb/tree/8889af49dce0ffadb2bcbed69950772102ca53d2)
  already splits root work, reallocates budgets across defensive replies
  and uses transposition-table hints during proof construction. These
  ideas are prior art. Compare certificates at matching tablebase cutoffs.
* [Massively Parallel Proof-Number Search](https://arxiv.org/abs/2511.10339)
  and its [SPOTS implementation](https://github.com/cizektom/spots)
  motivate a two-level scheduler with shared information. Their reported
  scaling is for Sprouts. Antichess requires an explicit treatment of
  cycles, player-specific moves, promotions and compulsory captures.

For a claimed solution, retain the initial FEN, the move history when
relevant, the verifier and exact rules, plus every legal defense.
Deduplicate closed subproofs only when their replay conditions match.
An unresolved budget is unknown. For a claimed draw, establish that each
player can avoid losing under the declared rules. For a claimed optimum,
establish both the attainable bound and why a better strategy is impossible.
