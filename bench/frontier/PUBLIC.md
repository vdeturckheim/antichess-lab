# Public coverage of three opening continuations

Checked 25 December 2026. Each of these **White wins** starts one or
more moves below a named line marked `?` in the Opening Explorer.
The Solution and Watkins explorers returned the exact FEN for each
position, with an empty move list and no win label there. The three
certificates cover two distinct branches, since the third starting position lies
inside the first strategy. The observations below concern public coverage.
They establish no priority of discovery.

| Input row | Position after the named line | Verified move | Replayed tree nodes |
|---|---|---|---:|
| [critical 13](critical.tsv#L13) | [Knight Variation, 6…Bd5](https://antichess.onrender.com/#pgn=e3_b5_Bxb5_Bb7_Bxd7_Bxg2_Bxe8_Bxh1_Bxf7_Qxd2_Nxd2_Bd5) | 7.Bxg8 | [113,165](results/thirteen/proof.json.gz) |
| [critical 17](critical.tsv#L17) | [Nilatac Gambit, 6…Qxa1](https://antichess.onrender.com/#pgn=e3_c5_Ba6_Nxa6_b4_cxb4_d3_Qc7_Nc3_Qxc3_Ne2_Qxa1) | 7.Rf1 | [101,807](results/focused/results.csv) |
| [resolve 3](resolve.tsv#L3) | [Knight Variation, 6…Bd5 7.Bxg8 Bxa2](https://antichess.onrender.com/#pgn=e3_b5_Bxb5_Bb7_Bxd7_Bxg2_Bxe8_Bxh1_Bxf7_Qxd2_Nxd2_Bd5_Bxg8_Bxa2) | 8.Bxh7 | [113,112](results/layered/results.csv) |

In the first strategy Black has [three captures](results/thirteen/defenses)
after 7.Bxg8. The reply 7…Bxa2 accounts for all but 53 nodes of the tree.
The standalone tree for that position has the same size and first move,
but some later choices differ from the subtree.
These results rule out specific Black moves. Resolving either named parent
as a White win requires covering every other Black defense too.

## The two named positions

**Knight Variation.** After 1.e3 b5 2.Bxb5 Bb7 3.Bxd7 Bxg2 4.Bxe8
Bxh1 5.Bxf7 Qxd2, the [opening index](https://antichess.onrender.com/openings/#pgn=e3_b5_Bxb5_Bb7_Bxd7_Bxg2_Bxe8_Bxh1_Bxf7_Qxd2)
marks 6.Nxd2 with a question mark. The index also lists 6.Kxd2 and
6.Bxd2. Those recaptures leave different material on d2.
[Andrejić's opening overview](https://perpetualcheck.com/antichess/openings.php)
§4.13 gives the 6.Nxd2 line an equals sign attributed to 2010.
[Fanyi Pu's discussion](https://pufanyi.com/blog/chess/antichess/openings/classical-defence)
mentions 6…Be4 against 6.Nxd2. The discussion of 6…Bd5 there follows
6.Qxd2, a different position.

**Nilatac Gambit.** After 1.e3 c5 2.Ba6 Nxa6 3.b4 cxb4 4.d3 Qc7
5.Nc3 Qxc3, [6.Ne2](https://antichess.onrender.com/openings/#pgn=e3_c5_Ba6_Nxa6_b4_cxb4_d3_Qc7_Nc3_Qxc3)
is marked `?`, as is the [same position via 2.b4](https://antichess.onrender.com/openings/#pgn=e3_c5_b4_cxb4_Ba6_Nxa6_d3_Qc7_Nc3_Qxc3).
[Andrejić §6.31](https://perpetualcheck.com/antichess/openings.php) gives
the line an infinity symbol. The [solution view at 6.Ne2](https://antichess.onrender.com/#pgn=e3_c5_Ba6_Nxa6_b4_cxb4_d3_Qc7_Nc3_Qxc3_Ne2)
had no moves or win label. The solution view supplied no strategy for 6…Qxa1 in
the canonical line.

## Why the score beside 6.Nxd2 is ambiguous

The [Solution Explorer after 5…Qxd2](https://antichess.onrender.com/#pgn=e3_b5_Bxb5_Bb7_Bxd7_Bxg2_Bxe8_Bxh1_Bxf7_Qxd2)
lists one move, 6.Kxd2, with a White win score of #32. Opening
[6.Nxd2](https://antichess.onrender.com/#pgn=e3_b5_Bxb5_Bb7_Bxd7_Bxg2_Bxe8_Bxh1_Bxf7_Qxd2_Nxd2)
directly shows a “See Analysis” panel, zero moves and the same #32 White
win label. Two sibling moves provide controls for interpreting that label.

| White's sixth move | Solution panel | Independently replayed from the displayed FEN |
|---|---|---|
| [6.Qxd2](https://antichess.onrender.com/#pgn=e3_b5_Bxb5_Bb7_Bxd7_Bxg2_Bxe8_Bxh1_Bxf7_Qxd2_Qxd2) | White #32 | [Black wins in a 95-node tree](public-audit.Qxd2.json.gz) starting with 6…Bf3 |
| [6.Bxg8](https://antichess.onrender.com/#pgn=e3_b5_Bxb5_Bb7_Bxd7_Bxg2_Bxe8_Bxh1_Bxf7_Qxd2_Bxg8) | White #32 | [Black wins in a 240-node tree](public-audit.Bxg8.json.gz) starting with 6…Rxg8 |

Thus the label alone cannot establish the outcome of the displayed FEN.
It is consistent with a score carried over from the previous position.
We did not inspect the server implementation. The observations concern
the presentation and leave the underlying proof data unchallenged.
The controls reproduce known tactical ideas discussed by
[Pu](https://pufanyi.com/blog/chess/antichess/openings/classical-defence).

### All 102 named positions

The [snapshot](public-audit.tsv) takes the first path per full FEN from
[survey.tsv](survey.tsv), then checks that exact PGN on the Solution
Explorer. All 102 returned empty move arrays. Of these, 90 showed an
analysis panel without a score, three showed a table with a question
mark, and nine showed an analysis panel with a White win label. Treat
the nine as leads for further checking. The TSV records the panel
separately from the literal score (`W#32` means a White #32 label).
The UCI column joins to the survey, and the PGN column supplies the
fragment after [the explorer URL](https://antichess.onrender.com/)`#pgn=`.
Queries were serial, cached and spaced apart. Each returned the requested
move sequence. In 79 cases the FEN matched exactly and in 23 the explorer
cleared an en passant field. We compared legal moves before and after
each change and found identical sets.

To inspect one result, use the linked page or repeat its read-only
request from the repository root. Check `data.fen`, `data.moves` and
`html.table`. The prefix selects the Solution Explorer (`/`), the
original tree view (`/watkins/`) or the name index (`/openings/`).

```sh
curl -fsS https://antichess.onrender.com/content \
  -H 'Content-Type: application/json' \
  -d '{"pgn":"e3_b5_Bxb5_Bb7_Bxd7_Bxg2_Bxe8_Bxh1_Bxf7_Qxd2_Nxd2","lang":"en","prefix":"/"}'
```

The two controls used [compact.cpp](../hard-search/compact.cpp) with
`TARGET_COLOR=black BLACK_DEPTH=96` and arguments `2000000 21 6 0`
followed by the output filename. Replay both offline.

```sh
mkdir -p build/lit2
c++ -O3 -std=c++23 tests/replay.cpp -o build/lit2/replay
for move in Qxd2 Bxg8; do
  case "$move" in
    Qxd2) fen='rn3bnr/p1p1pBpp/8/8/8/4P3/PPPQ1P1P/RNB1K1Nb b - - 0 6' ;;
    Bxg8) fen='rn3bBr/p1p1p1pp/8/8/8/4P3/PPPq1P1P/RNBQK1Nb b - - 0 6' ;;
  esac
  gzip -dc "bench/frontier/public-audit.$move.json.gz" > build/lit2/check.json
  build/lit2/replay "$fen" build/lit2/check.json
done
```

## Bounded search for transpositions

[public-audit.cpp](public-audit.cpp) searches legal histories from the
initial array through ply 14. It matches placement, turn and en passant
field, ignoring move counters. A lower bound sums the minimum moves needed
for each missing target piece on an empty board, allowing reuse of origins
and arbitrary diagonal pawn captures. This relaxation can underestimate
the cost. A second test checks whether the opponent has enough remaining
turns to remove excess pieces. The final equality check uses the actual
position reached by legal moves.

| Input | Through ply 10 | At ply 12 | At ply 14 |
|---|---:|---:|---:|
| critical 13 | 0 | 3 | 9 |
| critical 17 | 0 | 8 | 78 |
| resolve 3 | 0 | 0 | 3 |

Run from the repository root.

```sh
mkdir -p build/lit2
c++ -std=c++20 -O3 bench/frontier/public-audit.cpp -o build/lit2/histories
{
  sed -n '13p;17p' bench/frontier/critical.tsv
  sed -n '3p' bench/frontier/resolve.tsv
} | build/lit2/histories > build/lit2/paths.tsv
cut -f1,2 build/lit2/paths.tsv | uniq -c
```

All 1.e3 routes to critical 17 in this horizon start with 1…c5 or 1…c6.
The Watkins view supplies only 2.Bb5 against both
[1…c5](https://antichess.onrender.com/watkins/#pgn=e3_c5)
and [1…c6](https://antichess.onrender.com/watkins/#pgn=e3_c6).
None of the matching histories plays it. Routes starting with 1.Nc3,
1.b3 or 1.b4 lie outside the 1.e3 proof.

The three shortest routes to critical 13 and all routes to resolve 3
through ply 14 reach the same position after 6.Nxd2 or its equivalent.
Two take on d2 before taking on h1. The nine longer routes to critical 13
start 1.e3 b6, followed by 2.Be2, 2.Bd3 or 2.Bc4 and 2…b5.

The [Watkins view after 2…Bb7](https://antichess.onrender.com/watkins/#pgn=e3_b5_Bxb5_Bb7)
already shows no continuations. The [1…b6 view](https://antichess.onrender.com/watkins/#pgn=e3_b6)
selects 2.a4. The current Solution Explorer picks 6.Kxd2 on the main
route and [5.Kxd2 when Black takes on d2 first](https://antichess.onrender.com/#pgn=e3_b5_Bxb5_Bb7_Bxd7_Bxg2_Bxe8_Qxd2).
It also shows no strategy for [the alternative Nilatac order](https://antichess.onrender.com/#pgn=e3_c5_b4_cxb4_Ba6_Nxa6_d3_Qc7_Nc3_Qxc3_Ne2_Qxa1).

These are checks of the published views, with a finite history horizon.
The API and proof mirror listed in the [tree server README](https://github.com/niklasf/antichess-tree-server)
returned HTTP 404 for our Watkins query and mirror metadata request.
We did not scan the original binary tree for every occurrence. A longer
transposition, an omitted branch, a private solution or another publication
could still cover these positions.
