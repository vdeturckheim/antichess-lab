# From five-piece tablebase hints to self-contained proofs

On the 5...Qxd2 branch of [1.c4](../), a White pawn promotes to a non-royal king on a8. Black has a king, two rooks and a pawn. We obtained two Black winning strategies from these positions after 28.a8=K. The tablebase guided discovery. The final proof checker needs only the rules and the Black move streams.

| FEN | Boards before minimization | Boards in proof | Expanded nodes | Max plies | Quiet bound |
|---|---:|---:|---:|---:|---:|
| `K4k1r/7p/8/8/7r/8/8/8 b - - 0 28` | 1,804,006 | 571,616 | 161,298,363,422,644 | 130 | 97 |
| `K4k1r/7p/8/8/6r1/8/8/8 b - - 0 28` | 364,377 | 100,471 | 9,892,984,558,623 | 104 | 56 |

The original h4 traversal overflowed the independent verifier's unsigned 64-bit expanded-node count. In both cases we assembled a smaller proof by considering **all legal Black moves between already visited boards**. A different successor can avoid a large subtree without searching a new position. Costs are computed in 128 bits, skipping unrepresentable candidates. The resulting streams pass the unchanged 64-bit checker. This procedure optimizes within the visited graph and gives no global minimum guarantee.

## Reproduction

```sh
bash proving-c4/king/verify.sh
# Optional regeneration from public data
bash proving-c4/king/regenerate.sh
```

Replay builds the independent C++23 [verifier](../../bench/hard-search/check-dag.cpp) and compares both results with [the recorded output](results.csv). Columns give side-to-move result, expanded nodes, distinct boards, Black choices, maximum plies and a conservative quiet bound including the next zeroing move.

The optional Linux build uses Rust 1.95+, Cargo, GCC, GNU sed, curl and md5sum. It downloads only the [listed files](tables.md5) from the Lichess [giveaway](https://tablebase.lichess.ovh/tables/antichess/2-3-4-5-giveaway/) and [pawnless](https://tablebase.lichess.ovh/tables/antichess/2-3-4-5-pawnless/) archives into ignored storage. The published MD5 checksums identify the input versions. The [Rust traversal](offer.rs) prefers a WDL-winning move that offers an immediate capture, otherwise using Shakmaty's DTZ choice. It visits all legal White defenses. The [graph builder](induce.cpp) reconstructs the transitions, runs a widened version of [the minimizer](../../bench/frontier/merge.cpp), and emits the depth-first move stream. Regeneration compares it byte for byte before replay. No table files are redistributed.
