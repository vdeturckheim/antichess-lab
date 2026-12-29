# Graft a verified antichess strategy

Search a stream of proof trees for requested positions. A target can reuse the exact root, a transposed root or an internal subtree. The whole source proof must pass replay first. Every proposed result is replayed with the destination opening history before emission.

## Run

From the repository root on Linux with a C++20 compiler, run the following.

```bash
g++ -O3 -std=c++20 -I. bench/deterministic/reuse/graft.cpp -o graft
./graft proven.tsv targets.tsv >candidates.tsv
bash bench/deterministic/reuse/test.sh
```

* Both inputs are headerless, with two tab-separated fields. Use `-` for at most one input stream.
* A key is `x` followed by concatenated lowercase UCI moves from the initial antichess position. Include a promotion suffix, including `k` for a king.
* The second source field is one compact [replay](../../../tests/replay.cpp) JSON tree. The second target field is the exact six-field FEN reconstructed from the path. Use no castling rights and preserve the en passant square after every double push, including when there is no capture.
* Output is key, tab, compact JSON. A distinct target key appears once, in first-request order. Shorter JSON wins among passing proposals, then lexicographically smaller bytes. Missing keys stay unknown. An invalid source, illegal prefix or inconsistent target aborts before output. A failed destination replay rejects that proposal only. Diagnostics go to stderr.

The lookup compares piece placement and turn. A hash collision cannot bypass equality. En passant and clock differences are permitted during matching because destination replay checks the actual moves and clock. Repetitions are rejected conservatively on placement and turn, even if an en passant right changed. The replay checker imposes a 512-ply path limit and rejects nonterminal positions at 99 quiet plies. No tablebase or external archive is required.

Memory grows with the requested positions, retained proof bytes, and one source line plus its candidate references. Highly repeated positions can produce many candidates. This tool copies a complete strategy for each hit. It does not combine partial strategies, prove draws or establish global proof minimality.

## Larger replay check

The [sample targets](pvN-targets.tsv) are the roots and selected descendants of six [pawn versus knight certificates](../../cluster/critical/reuseaudit/np.tsv.gz). Some requested keys coincide.

```bash
set -eo pipefail
r=bench/deterministic/reuse
c=bench/cluster/critical
gzip -dc "$c/reuseaudit/np.tsv.gz" >book.tsv
./graft book.tsv "$r/pvN-targets.tsv" >result.tsv
tac book.tsv | ./graft - "$r/pvN-targets.tsv" | cmp - result.tsv
g++ -std=c++20 -O3 -I. "$c/campaign/audit.cpp" -o audit-d6
./audit-d6 <result.tsv | awk '{nodes+=$3}END{print NR,nodes}'
```

On one ARM CPU thread, processing 277,324 source nodes took 0.166 seconds in a single warm-file trial. All 14 distinct requested positions passed the separate d6 audit, totalling 455,881 replay nodes with overlap. Reversing the source file gave identical output. These targets were constructed from the book to exercise the code. This test does not estimate hit rates on unsolved openings.

## Reachability of unresolved d6 replies

Run `bash bench/deterministic/reuse/d6.sh NEW_DIR` to rebuild the [109-reply snapshot](../d6-open.txt), export a public source corpus, enumerate alternate opening orders and replay candidate grafts. The output directory requires roughly 1 GB and must be new. The sources are the [opening hunt](../../openhunt/results0/), [c4 root studies](../../c4root/), [d6 archive](../../../proving-c4/d6/), [second CPU study](../../cluster/critical/leverage/round2/) and [motif pairs](../../cluster/critical/campaign/motifs/). The original Black strategy stream verifier checks 158 DAGs before expansion.

[orders.cpp](orders.cpp) enumerates all 46,264,162 legal antichess move sequences of length six from the starting board. The 109 positions after 1.c4 b5 2.cxb5 d6 and a third move by each side have distinct layouts. Across all six-ply move orders, 414 paths reach one of those layouts.

* 106 of the 109 layouts admit another order. For 79, an alternate order even reproduces the entire six-field FEN.
* 76 admit a different first move and 68 reach the same FEN via a different first move. The initial moves are 1.Na3, 1.a3, 1.a4, 1.b3, 1.b4 and 1.f4. No six-ply match starts 1.e3.
* The three exceptions to move-order reuse are 3.g4 Bxg4 and both Black captures after 3.b6. This bound applies only to six plies. Longer routes remain possible.

In `matches`, each line gives the tracked key, another key (including the original as a control), full FEN equality, equality of effective en passant rights and clock, then equality of effective en passant rights alone. All lines already match placement and turn. Even a full FEN match requires replay on its new history.

The `corpus.tsv` export contains 846 proof rows with 7,193,560 replay nodes including overlap. We searched ten third-move parents, 109 reply roots, 1,181 White fourth moves and 20,093 Black fourth moves. Three fourth-move pairs repeat their earlier position and are excluded. Of 21,390 remaining targets, **none of the 109 reply roots** had a valid strategy in the corpus. The 76 verified grafts comprised 22 exact Black wins after White's fourth move, 22 White losses inside those strategies and 32 White wins after Black's fourth move.

Two of the 32 wins lack exact source keys and passed the separate opening verifier. The [transferred certificates](additional.tsv.gz) cover **3.a3 e6 4.a4 d5** (2,631 nodes) and **3.b6 cxb6 4.b3 g5** (8,393 nodes). These are reuse results. They do not establish historical novelty.

Three White fourth moves have two Black answers with a verified White win against exactly one. The file `one-left.tsv` contains the outstanding answer for each.

| White plan | Covered | Missing |
|---|---|---|
| 3.Na3 e6 4.b6 | 4...axb6 | 4...cxb6 |
| 3.b4 e6 4.b6 | 4...axb6 | 4...cxb6 |
| 3.Qa4 Bh3 4.Qxa7 | 4...Bxg2 | 4...Rxa7 |

A verified White win on a missing answer would exclude that particular Black third reply. It would leave the other responses to White's third move unresolved. These small boundary sets say nothing about the cost of solving the missing positions.
