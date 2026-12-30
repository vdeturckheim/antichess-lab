# Two winning replies to 3...a5 and 3...a6

A subsequent [automatic repair run](automatic/) reduced each strategy to **84,757 nodes**. The figures below describe the first discovery and its curated reproduction.

After **1.c4 b5 2.cxb5 d6 3.a3** the following Black moves lose in antichess.

| Black | White | Proven side | Strategy tree nodes |
|---|---|---|---:|
| 3...a5 | 4.bxa6 en passant | White | 100,928 |
| 3...a6 | 4.bxa6 | White | 100,928 |

These results eliminate two Black replies. Neither 3.a3 nor 1.c4 follows from them. Both captures lead to the same position with the halfmove clock reset. We store one strategy in `ordinary.tsv.gz` and replay the full strategy under **each** history. The proof covers all three replies to 4.bxa6, including 4...Rxa6, 4...Nxa6 and 4...Bxa6.

## Check the certificate

From the repository root with Bash, gzip, awk and a C++23 compiler on Linux, run

```sh
bash bench/deterministic/week/shortcut/verify.sh
```

The independent square-based verifier [check.cpp](../../check.cpp) replays from the initial array. A separate parser [bits.cpp](bits.cpp) checks the same trees using the engine's bitboard move generator. Both compare sign and node count against `twins.sign`. The sign is relative to the side to move. A winning node needs one legal move and a losing node needs every legal move exactly once. Both replays reject repeated placements with the same turn and reject nonterminal positions from 99 quiet plies onward. The tests require rejection of a stale en passant attempt and a quiet move when a capture is forced.

## Rebuild the strategy from scratch

Choose an unused output path and allow about 2 GiB RAM. This is a single-threaded CPU run.

```sh
bash bench/deterministic/week/shortcut/rerun.sh build-shortcut
```

The script builds the solver, [combiner](../../combine/combine.cpp) and both verifiers. It runs the 13 searches in `targets.tsv`, verifies the extracted subproofs, composes parents bottom up and requires byte identity with the stored certificate. Each job has a full prefix, slot cap, profile and scale. The recorded `attempts.csv` sums to 209,660,647 expansions and 19.43 seconds on one ARM CPU thread in a shared system. These are search and extraction times **for the selected jobs**. They exclude exploratory attempts, compilation, joining and separate verification. This is a reproducibility measurement, with no GPU comparison or claim about time to discovery. The largest cap reserves 61 million 20-byte search slots plus a cache indexed by 21 bits.

## Finding the shortcut

A bounded search gave an incomplete strategy. We retained the solved siblings and spent fresh budgets only on the remaining opponent replies. In the 4...Bxa6 5.Qc2 line, one continuation reached 18.Nh3 with expensive endings. Trying alternative White moves at that earlier decision exposed 18.g3. Five of the six replies yielded to small searches, leaving just 18...Nh6 for a larger budget. See the last six prefixes in `targets.tsv`.

To apply the same split to a different full history after building, run

```sh
bin=build-shortcut/bin
"$bin/split" xc2c4b7b5c4b5d7d6a2a3a7a6 white 34000000 16 4 8 open.txt > pieces.tsv
"$bin/check" < pieces.tsv > square.sign
"$bin/bits" < pieces.tsv > bitboard.sign
cmp square.sign bitboard.sign
```

The last numeric argument bounds how far to descend when collecting subproofs. `open.txt` lists obligations under one tentative strategy. It may be empty even if the prover lost, so always inspect the verified sign. An empty `pieces.tsv` means there was no certificate to replay. Search limits, impossible bishop exchanges and cycles can prune a strategy but never count as proofs. For unproved target moves the extractor prefers a high ratio of the opponent's proof to disproof costs, with a unit pseudocount. At opposing nodes it inspects every child or defers the entire position if replies remain unallocated. The independent replay and bottom-up composition determine which parents are actually closed.
