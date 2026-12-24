# CUDA Antichess

A research project to measure how quickly CUDA can produce independently verifiable mathematical proofs of antichess positions.

## Research question

Can batched GPU proof-number search reduce wall-clock time to a verified proof compared with an optimized CPU solver?

The first target is to independently prove that 1.e4 loses for White from the standard starting position. Smaller known proofs will serve as preliminary benchmarks.

## Roadmap

- M1 — Implement CUDA move generation and validate legal moves against python-chess, including mandatory captures, en passant, king promotions, non-royal kings and stalemate wins.
- M2 — Implement CPU proof-number search and a batched CUDA solver. Handle transpositions, repetition and cycles explicitly. Export certificates checked by an independent CPU verifier.
- M3 — Search for smaller verified proofs of previously solved positions.
- M4 — Investigate unresolved opening positions.

Start with one NVIDIA GB10 GPU. Evaluate multi-GPU distribution once the single-GPU solver shows a measurable benefit. Explore learned search guidance after the exact solver is established.

## Benchmark protocol

Report wall-clock time to verified proof, expanded and unique positions, peak memory, certificate size, energy consumption and speedup versus CPU. Record hardware, software versions, ruleset, search budgets and configuration. Distinguish independent discovery from experiments using existing proof or tablebase lookups.

Initial opening targets include 1.d4, 1.d3, 1.e4, 1.Nc3 and 1.Nf3.

## Planned architecture

C++23 bitboard engine, CUDA kernels using CUB/Thrust where appropriate, an independent CPU verifier, memory-mapped proof storage and eventually a Go distributed coordinator and interactive explorer.

## Prior work

- [Watkins — Losing Chess](https://magma.maths.usyd.edu.au/~watkins/LOSING_CHESS/ICGA2016.pdf)
- [Antichess Tree Server](https://github.com/niklasf/antichess-tree-server)
- [perft_gpu](https://github.com/ankan-ban/perft_gpu)
- [Variant-TB](https://github.com/fairy-stockfish/variant-tb)
- [Fairy-Stockfish](https://github.com/fairy-stockfish/Fairy-Stockfish)
- [Massively Parallel Proof-Number Search](https://arxiv.org/abs/2511.10339)
- [Antichess Solution Explorer](https://antichess.onrender.com/)

These are starting references for the literature review. Novelty and performance remain research questions.

## Status

Project initialization. Implementation and benchmark results are pending.
