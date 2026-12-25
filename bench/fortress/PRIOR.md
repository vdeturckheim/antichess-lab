# Opposite bishops, promotion and the stalemate exception

Source review and reproduction, 25 December 2026.

## What was already known

* Mark Watkins explicitly describes using a lone bishop against material including an opposite-colored bishop during proof search in [*Losing Chess: 1. e3 wins for White*, §3.2, footnote 5](https://magma.maths.usyd.edu.au/~watkins/papers/LCsolved.pdf#page=3). His objective was to prove a White win, so a draw sufficed as a refutation. His [joint FICS/International convention, §1](https://magma.maths.usyd.edu.au/~watkins/papers/LCsolved.pdf#page=1) awards a win on stalemate only to a player with **fewer** men. A surviving White bishop precludes that outcome against a lone Black man. Under [Lichess antichess rules](https://lichess.org/variant/antichess) White wins on stalemate at any material count. This distinction matters even with three pieces.
* The [2020 Lichess forum example](https://lichess.org/forum/lichess-feedback/bishop-vs-opposite-colored-bishop-and-pawn-in-antichess) and [issue 6747](https://github.com/lichess-org/lila/issues/6747) give the b/g-file exception explicitly. Swap sides and reflect ranks in the a1, b2, b1 diagram to get the two-man White witness on a8, b7, b8 here. The [July 2020 discussion](https://github.com/lichess-org/lila/issues/6747#issuecomment-657047861) raises the difficulty of extending this test to extra pawns and capture sequences. The question there concerns **possible** wins for adjudication after a flag. Optimal play is a separate question.
* [*The Ultimate Guide to Antichess*, chapter I](https://www.scacco.it/data/attachments/8657/chapteri-antichess.pdf) identifies opposite-colored bishops as a drawing resource. The [Lichess discussion of promotions](https://lichess.org/forum/general-chess-discussion/promotions-in-antichess) specifically recommends promoting to an opposite-colored bishop when seeking a draw. Both the motif and the promotion idea have clear precedent.

## Two ways the shortcut fails

1. **White can still win without a b- or g-pawn.** Start with `6BR/4bP1P/8/8/8/8/8/8 b - - 0 1`. Black can legally play `e7f8`. In [the resulting fh diagram](catalog.csv) White's g8 bishop is blocked by both pawns, the h8 rook by its own bishop and h-pawn, and the pawns by the two pieces ahead. No capture exists. White wins immediately. This example shows possibility only. Black had eight other moves.
2. **White can lose even when self-stalemate is excluded.** In `8/8/8/8/8/b7/8/R6B w - - 0 1`, White's sole legal move is `a1a3`. White's bishop survives, but taking the last Black man wins for Black. A bound ruling out a White win still needs a separate White escape strategy to establish a draw.

## Scope of this result

I reran `bash bench/fortress/verify.sh --sat`. Both 256-row catalogs passed, as did the 149 bishop escapes and 554 winning trees. The [draw list](draws.tsv) contains 183 distinct board-and-turn pairs. The 30 pre-promotion draws split into 18 advances from g2, 10 captures from f2 and 2 captures from h2, all landing on g1. In each of these 30 cases only the bishop draws. The other four promotions lose to the replayed White strategies. Of 149 immediate promotion parents and 57 earlier White positions examined by the checker, 30 and 4 respectively have both draw bounds established. Missing bounds do not determine the other outcomes.

The [static catalogs](README.md) ask for minimum White material over all subsets of each allowed file set. The [inventory refinement](inventory/README.md) also charges surplus pieces to the original eight pawns. Neither computation certifies reachability of arbitrary stalemate diagrams. The legal paths for the 183 specific positions are a separate check.

I did not locate these full file-set classifications or the exact set of certified continuations in the sources reviewed. The review includes the cited paper, public book excerpt, Lichess discussions and issue history. It cannot exclude earlier play, books, engine heuristics, private analyses or transposed database entries. No priority or opening result follows.
