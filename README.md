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

## Prototype

Build a CPU-only executable on any C++23 toolchain:

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build
```

On a GB10 with CUDA 13, configure with:

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DENABLE_CUDA=ON -DCMAKE_CUDA_ARCHITECTURES=121
cmake --build build -j
```

The executable reads one FEN per line and emits the sorted legal UCI moves. Choose `cpu` or `gpu`. Validate against an independent implementation:

```sh
python3 -m venv .venv
.venv/bin/pip install python-chess==1.999
.venv/bin/python tests/compare.py build/antichess --mode cpu
.venv/bin/python tests/compare.py build/antichess --mode gpu
```

The bounded breadth-first AND/OR prototype supports one position and a maximum stored-node budget. It emits a JSON certificate or an unknown outcome. Verify any certificate independently before accepting it.

```sh
fen='8/8/8/8/8/8/p7/R7 w - - 0 1'
printf '%s\n' "$fen" | build/antichess gpu prove 10000 > proof.json
.venv/bin/python tests/verify.py "$fen" proof.json
```

This initial implementation uses a square array and one CUDA thread per position, with CPU-side tree expansion and proof propagation. Draw history is checked by the verifier, and the search itself does not yet track repetition or move-count draws. Proof-number scheduling, bitboards, compact GPU output and transposition deduplication remain planned.

### Initial GB10 measurements

ASUS GX10, CUDA 13.0.88, single process per run, release build. Move generation includes GPU startup, allocations and copying results to the host. All 100,000 generated positions matched python-chess in each mode.

| Experiment | CPU | GPU |
|---|---:|---:|
| Legal moves, 100,000 positions | 16.0 ms | 332.9 ms |
| Two-node loss certificate, search only | 0.015 ms | 259.6 ms |
| After 1.e4, 1 million stored nodes | 82.1 ms | 360.4 ms |

Both modes produced an independently verified two-node loss certificate. The 1.e4 experiment expanded 61,886 positions in both modes and returned unknown. These are single-run baseline measurements; meaningful time-to-proof comparisons require harder solved positions and repeated trials.
