# What was already public for six and seven pieces?

Survey date **25 December 2026**. We use `Xⁿ v Y` for *n* identical
White pieces against one Black piece, where X and Y independently range
over N, B, R, Q and K. A king is an ordinary piece. Each layer has 25
material classes. Five against one is six pieces. Six against one is seven.

**Six-piece outcomes are established prior work.** All 25 five-against-one
classes have public WDL and DTZ files. For the seven-piece layer, we found
public answers to individual positions, but no published exhaustive WDL
or optimal terminal-distance census for these 25 classes in the sources
checked. Even for six pieces the metrics matter. A zeroing move, here a
capture, may leave a long game to play.

A defensible description for completed classes is *independently computed
and verified unclocked outcomes and optimal plies to termination for the
specified homogeneous material, with both sides to move*. Give the actual
class list and verification coverage. This study covers a narrow subset
of seven-piece antichess. It makes no claim of first discovery or
reachability from the initial array.

## Evidence by source

* **Earlier solving work.** [Watkins, §3.4.2](https://magma.maths.usyd.edu.au/~watkins/LOSING_CHESS/LCsolved.pdf#page=5)
  reports six-unit tables including five against a king, initially excluding
  bishops and queens on the larger side. That family overlaps this one.
  The reported extrema use distance to conversion (DTC).
  [Frâncu's Colibri](https://catalin.francu.com/colibri/www/about.php)
  describes five-piece DTC with score clipping. Neither result establishes
  the optimal number of plies to the end for every six-against-one board.
* **Six-piece public data.** In [the 2016 TalkChess discussion](https://talkchess.com/viewtopic.php?t=61832),
  Syzygy's author reports generating all 5,754 six-piece suicide tables
  and explains the pawnless equivalence with giveaway. The Lichess
  [pawnless listing](https://tablebase.lichess.ovh/tables/antichess/6-pawnless/)
  has 2,310 `.stbw` and 2,310 `.stbz` names. We matched every one of
  the 25 homogeneous stems to both extensions, all dated 16 December 2016.
  The [giveaway listing](https://tablebase.lichess.ovh/tables/antichess/6-giveaway/)
  adds 3,444 `.gtbw` and 3,444 `.gtbz` names for pawnful material.
  These are directory checks. We did not validate every file's contents.
* **Seven-piece scope.** [Syzygy's 2018 count](https://talkchess.com/viewtopic.php?p=762991)
  gives 5,390 possible pawnless seven-piece classes. This follows separately
  from the 1+6, 2+5 and 3+4 partitions with repeated types allowed,
  giving 1,050 + 1,890 + 2,450. The [variant-tb build](https://github.com/fairy-stockfish/variant-tb/blob/9f61d2545144ff628eb958279965254f46bea0b2/src/Makefile#L13-L14)
  sets its piece limit to seven. Neither a class count nor a build limit
  documents completed generation. The [Lichess antichess index](https://tablebase.lichess.ovh/tables/antichess/)
  listed no seven-piece directory.
* **Distance services.** The [endgame explorer](https://antichess.onrender.com/endgames)
  accepts up to four pieces. The [variant DTW API](https://github.com/tolius/variant-tb-api/tree/2ab835121d9716cc6f873c7d9a12264dcdbead9c)
  specifies 714 two-to-four-piece antichess tables. The [Lichess DTW code](https://github.com/lichess-org/lila-tablebase/blob/66cf731a6cb9e39f039499a2c0aa2b3c05b7b24d/src/antichess_tb.rs#L32)
  also stops at four. Here “DTW” means plies to a terminal win under
  optimal resistance, with draws for endless play. “DTM” in a standard
  chess service usually refers to checkmate, which does not occur here.

### Comparing rule sets

The [giveaway documentation](https://github.com/fairy-stockfish/variant-tb/blob/9f61d2545144ff628eb958279965254f46bea0b2/docs/variants/giveaway.md)
uses a stalemate win and a move clock. FICS suicide scores stalemate
differently. For this particular family, stalemate with material remaining
is impossible throughout the capture closure. Consider the graph of unit
moves for a slider, king steps or knight jumps. Each connected component
has 64 squares, or 32 for a bishop. With at most six friendly pieces of
one type occupying any component, an edge must lead out of that occupied
subset. Its destination allows a move or capture. Compulsory capture can
suppress quiet moves only when a capture is already available. Thus the
stalemate convention cannot distinguish these tables. Clock conventions
can still affect scores. Preserve cursed-win and blessed-loss labels if
encountered and specify any mapping to unclocked outcomes.

## Live probes

[public.tsv](public.tsv) records **37 distinct positions** submitted to the Lichess antichess
endpoint. The category is relative to the mover. Dashes denote null
distance fields. The last three columns count returned moves, moves
with unknown successor category and moves flagged as zeroing. All probes
start with White to move and a fresh clock. The sample is deliberately
structured and cannot estimate the fraction of positions covered.

For each of the 25 seven-piece classes we put White on a1 through f1 and
Black on g8. All legal first moves are quiet. The endpoint returned 19
wins, one draw, one loss and four unknowns. All 19 wins had DTZ 2.
No sample returned DTW or DTM. The two positions below illustrate why a
single successful probe gives little information about class coverage.

| Same seven-piece class | Public result | Unknown successors |
|---|---|---:|
| [Black knight on g8](https://tablebase.lichess.ovh/antichess?fen=6n1/8/8/8/8/8/8/NNNNNN2_w_-_-_0_1) | Unknown | 21 of 21 |
| [Black knight on h1](https://tablebase.lichess.ovh/antichess?fen=8/8/8/8/8/8/8/NNNNNN1n_w_-_-_0_1) | Win, DTZ 2 | 0 of 21 |

The [probe code](https://github.com/niklasf/shakmaty/blob/08451dd1e0f03e5ac7c32e68769c02309a60fa72/shakmaty-syzygy/src/tablebase.rs#L528-L587)
searches compulsory captures and threats forcing a capture before needing
a stored WDL score. The [server](https://github.com/lichess-org/lila-tablebase/blob/66cf731a6cb9e39f039499a2c0aa2b3c05b7b24d/src/tablebases.rs#L191-L193)
can assign the root category from the best successor. In particular, the
[drawing bishop sample](https://tablebase.lichess.ovh/antichess?fen=6b1/8/8/8/8/8/8/BBBBBB2_w_-_-_0_1)
returned a draw category with a null root DTZ. An unknown response remains
unknown. The TSV also includes six checks at six pieces and five eight-piece
controls. Two eight-piece controls force immediate capture of Black's
last piece. These rows are outside the six-against-one comparison.

## Recheck

Run from the repository root. The first check expects 50 entries and
no missing filename. The second repeats one representative probe.

```sh
mkdir -p build/lit7
curl -fsSL https://tablebase.lichess.ovh/tables/antichess/6-pawnless/ \
  -o build/lit7/index.html
for x in N B R Q K; do
  for y in N B R Q K; do
    for ext in stbw stbz; do
      name="$x$x$x$x${x}v$y.$ext"
      grep -F "href=\"$name\"" build/lit7/index.html || exit 1
    done
  done
done
curl -fsSG https://tablebase.lichess.ovh/antichess \
  --data-urlencode 'fen=6n1/8/8/8/8/8/8/NNNNNN2 w - - 0 1'
```

The search included publication and repository indexes, TalkChess,
Lichess and web queries combining *antichess*, *losing chess*, *suicide*
or *giveaway* with piece counts, WDL, DTW, DTC, DTZ and material strings
such as `NNNNNNvN` and `KKKKKKvK`. Private runs, unpublished statistics
and tables under other naming conventions may exist.
