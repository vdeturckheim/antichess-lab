# Replaying a ten-billion-node strategy in 39 KB

Two positions late in a **1.b4** variation produced large forced wins
for Black. The smaller position has five pieces. Its selected strategy
would require visiting **10,255,819,682** nodes as a tree. A stream of
7,763 Black choices takes **39,103 bytes** before compression. These
are sizes of particular verified strategies. We make no claim about
their global minima or first discovery of the underlying wins.

| Position after White's move | Expanded nodes | Distinct states | Black choices | Longest line (plies) |
|---|---:|---:|---:|---:|
| [25.Nxa3](proofs/b4-stagegraph1.dag.gz) | 10,255,819,682 | 11,796 | 7,763 | 78 |
| [24.Nxb5](proofs/b4-stagegraph2.dag.gz) | 1,000,659,152 | 8,088 | 5,254 | 62 |

The two roots in order are

```text
r7/8/6p1/4P3/8/N7/P7/8 b - - 0 25
r7/8/6p1/1N2P3/p7/8/P7/8 b - - 0 24
```

[The full lines](dag-stress.lines) begin with row 5 of
[the opening file](../../tests/harder.fen), followed by moves after
1.b4. The first position is a continuation of the second after
24...a3 25.Nxa3. Different searches selected different strategies.
The two counts therefore need not decrease along that continuation.

## A full strategy after 4.d3

After **1.b4 c5 2.bxc5 a5 3.c6 Nxc6 4.d3**, this
[Black win](proofs/b4-d2d3.dag.gz) contains 2,219,481 distinct
positions and 965,931 Black choices. Its expanded tree has
**979,999,800 nodes**. Maximum length is 116 plies and the largest
quiet prefix count is 35. The independent verifier agreed on both the
GB10 host and the Arm Mac. This establishes the result at the stated
root only. It is a known branch of the antichess opening solution.
The new certificate was assembled from 1,645 locally verified fragments
including the 24.Nxb5 strategy above.

## Replay

From a clean checkout with a C++23 compiler, Bash and gzip, run

```sh
s=bench/hard-search
"$s/check-dag.sh"
"$s/replay-dag.sh" >build/verified.csv
diff "$s/strategy.csv" build/verified.csv
```

[The independent verifier](check-dag.cpp) uses the square-array rules,
including mandatory captures, en passant, non-royal kings, all five
promotions and stalemate victory. It imports neither a solver nor
stored evaluations. [Tests](check-dag.sh) cover a forced en passant
capture, all promotion types, an illegal quiet move, a repeated
position, wrong terminal winner, truncated or extra input and a
halfmove claim.

To check one decompressed UCI stream, call
`build/check-dag "FEN" file.dag` with a full FEN, including clock.
The checker is specialized to strategies for **Black**. Its first
CSV field gives the outcome for the side to move. The following fields
give tree size, exact positions visited, Black choices read, maximum
ply and the maximum quiet prefix count defined below.

## Format and soundness

1. Start at the supplied FEN and traverse depth first. Each first
   visit to a nonterminal Black position consumes one line containing
   one legal UCI move. At White positions traverse every legal defense
   in lexicographic UCI order. Terminal states consume nothing. Reject
   any terminal where White wins, any missing choice or any leftover
   input.
2. The state key contains all 64 squares, the side and the exact en
   passant byte. Re-entry before completion fails. Revisiting a closed
   state reuses the checked result. A cycle with the same placement
   and side but a lost en passant right needs special care. After
   traversal, each en passant state whose counterpart without that
   right exists is tested for a path to it using only noncapturing
   nonpawn moves. Any such path fails. Captures reduce material,
   promotions reduce pawn count, and all other pawn moves reduce the
   distance of those pawns to promotion. None can restore the board.
3. Count a terminal's quiet prefix as zero. For any other state, count
   one for that state, plus the longest child prefix among nonzeroing
   moves (zero if none). Require at most 99 everywhere and include the
   FEN clock at the root. This rejects a nonterminal at clock 99 on
   any path. Storing only the incoming clock of the first visit would
   miss claims on later visits.
4. Count one node plus the checked sizes of every strategy child at
   each occurrence. Arithmetic overflow, excessive depth and cycles
   all fail closed. The derivation covers every path without writing
   a separate copy of every repeated subtree.

## Construction

The [seeded solver](discount.cpp) can share a completed search vertex
or immutable imported subtree during extraction. It then optimizes
over the union of positions via [the graph minimizer](../frontier/merge.cpp).
[The writer](strategy.hpp) exports only the selected choices. The
[assembler](join-dag.cpp) can also ingest a list of replayed JSON
trees or UCI streams and their move prefixes, recompute candidate
choices and emit a new stream. **Every resulting stream requires
independent replay**. This permits recombination even when a parent
has a different draw history. The checker decides whether the new
strategy is valid at that root.
