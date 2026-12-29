# Transferring 1.c4 b5 2.cxb5 d6 strategies

Can a certificate eliminate another Black reply without another proof search? We tested the [103 known White wins](../README.md) against the other 116 positions in the ten tracked rows. The sweep found **no further third-reply exclusions**. It did find two shorter certificates and 27 verified wins at a later boundary.

## Smaller strategies

| Destination | Reuse | Original nodes | Replacement nodes |
|---|---|---:|---:|
| 3.b3 Qd7 | Play 4.f4 and use the continuation of 3.f4 Qd7 4.b3 | 918 | 322 |
| 3.Qa4 a6 | Play 4.bxa6 and reuse the strategy from 3.Qa4 a5 4.bxa6 en passant | 887 | 838 |

After the two pawn moves in opposite orders the potential en passant fields differ. The transferred continuation was replayed at the destination. The second example exchanges an ordinary capture for en passant, with identical UCI text. [Both certificates](reductions.tsv.gz) save 645 replay nodes in total compared with the previously recorded strategies. Neither is claimed minimal.

## Tests

1. The checker reconstructs all 219 legal paths in the ten rows. Each source is checked from the initial position with its entire history and current quiet clock. Cross-checking distinct known paths produced 20 successful directed transfers, including the b4 a5 and b4 a6 control pair.
2. Trying each strategy verbatim against every remaining target gave zero wins in 11,948 attempts. Trying every legal fourth White move followed by each archived Black-to-move strategy gave zero wins in 133,282 attempts. This permits changing the first White move, as in the first reduction above.
3. The checker indexes subtrees by piece layout and side, retaining boards with at least 28 pieces. These target junctions through move four cannot have fewer. Clocks and en passant are omitted only when finding candidates. The verifier uses all destination rules, clocks and history before accepting a transfer.
4. Across 22,851 junctions after 4.White or 4...Black, 27 matched layouts provided a valid strategy. All matches occurred after a Black fourth move. Seven accepted transfers changed the ply boundary and four changed the quiet clock. Counts can overlap. No White fourth move obtained coverage of every legal Black reply.

The [27 fourth-pair certificates](pairs.tsv.gz) contain 80,791 replay nodes, counting overlaps. They include 3.a3 e6 4.a4 e5 and several continuations of 3.b6 cxb6. Their exact paths are absent from the three deeper archives checked here. These are local transpositions, with no priority or historical novelty claim.

## Reproduction

Run `bash proving-c4/d6/transfer/check.sh` from the repository root on Linux. The [sweep](sweep.cpp) requires C++20. It regenerates and compares the [counts](results.csv) and decompressed certificates, then runs the independent opening-path checker on both output sets. The original 103-row baseline is preserved.
