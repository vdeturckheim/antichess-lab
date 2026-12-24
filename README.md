# CUDA Antichess

A C++23 proof-number solver for antichess with CPU and CUDA frontier expansion.
The first experiment asks whether GPU expansion reduces time to an independently
checked winning strategy on a single NVIDIA GB10.

## Results on the ASUS GX10

The CPU was faster on all three solved openings. After **1.e4**, both backends
found **1...b5** and proved a forced win for Black. The CPU certificate contains
242 nodes. Each run starts from the FEN alone, without opening books, tablebases
or stored answers.

| White opening | CPU, batch 32 | CPU, batch 256 | CUDA, batch 256 |
|---|---:|---:|---:|
| 1.e4 | 3.33 ms | 8.19 ms | 13.36 ms |
| 1.d4 | 5.31 ms | 14.29 ms | 22.68 ms |
| 1.d3 | 3.22 ms | 3.14 ms | 10.99 ms |

Each cell is the median of 11 warm solves after one warm-up pass. Timing starts
before resetting the tree and ends after C++ verification and JSON construction.
It excludes FEN parsing, process and CUDA startup, and writing stdout. Every
trial builds a fresh tree, reusing allocated capacity. The storage limit was
10 million nodes per position. The host used GCC 13.3, CUDA 13.0.88, SM 121
and a Release build. OpenMP uses six threads for CPU frontiers of at least
256 positions. Smaller frontiers run serially.

A preliminary sweep tested batch limits of 1, 8, 32, 128, 256, 512, 1024
and 2048 on these same openings. Batch 32 gave the lowest aggregate CPU
time and 256 gave the lowest CUDA time. Comparing both at 256 holds the
search schedule constant. Larger batches can expand more positions before
the tree receives a result. CUDA also synchronizes with the host each batch.

The [99 measured trials](tests/gb10-times.txt) include the matched-batch
control. These openings favor a CPU implementation. A GPU-resident search
would need a separate comparison because this version keeps the tree on
the host.

### Larger search after 1.Nc3

Neither backend solved this opening within the storage limits below.
These are single runs to a fixed budget. Read each row horizontally for
equal work. Changing batch width also changes which nodes are searched.

| Stored node limit | Batch | Expanded positions | CPU | CUDA |
|---:|---:|---:|---:|---:|
| 100 million | 1,024 | 9,503,984 | 3.279 s | 2.666 s |
| 100 million | 4,096 | 9,517,298 | 2.265 s | 2.018 s |
| 100 million | 16,384 | 9,442,447 | 1.720 s | 1.742 s |
| 1 billion | 256 | 119,206,977 | 41.56 s | 45.95 s |
| 1 billion | 16,384 | 87,789,368 | 15.73 s | 14.55 s |

The 256-wide billion-node run includes process-level CUDA initialization
inside the search timer. The wider runs warm up with 1.e4 first.

```sh
for mode in cpu gpu; do
  (head -1 tests/openings.fen; head -1 tests/harder.fen) |
    OMP_NUM_THREADS=6 build/antichess "$mode" prove 100000000 4096 >/dev/null
done
```

## Build and reproduce

A CPU build requires CMake and a C++23 compiler.

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build -j
ctest --test-dir build --output-on-failure
build/antichess cpu prove < tests/openings.fen > cpu.jsonl
```

On the GB10, enable CUDA and run the comparison.

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DENABLE_CUDA=ON \
  -DCMAKE_CUDA_COMPILER=/usr/local/cuda/bin/nvcc -DCMAKE_CUDA_ARCHITECTURES=121
cmake --build build -j
OMP_NUM_THREADS=6 build/antichess gpu prove < tests/openings.fen > gpu.jsonl
bash tests/benchmark.sh | sort -k1,1 -k2,2n -k4,4n | awk 'NR%11==6'
```

The benchmark columns give backend/batch, one-based FEN index, trial and
microseconds through verification. The script exits with an error on an
unsolved position. Use `CONFIGS="cpu/32"` for a CPU-only run.

The CLI accepts `antichess cpu|gpu prove [node_limit] [batch_limit]` and
reads one FEN per line. The JSON outcome is relative to the player to move.
Omit `prove` to list sorted legal UCI moves. Search diagnostics go to stderr.
The default node limit is 10 million. One billion nodes requires about 20 GB
of tree storage.

## Proof semantics

Captures are compulsory, including en passant. Kings are non-royal, castling
is disabled and promotion includes kings. A player wins by shedding all
pieces or having no legal move. Search uses bitboards and follows up to 12
forced moves per frontier item. The CPU handles selection and proof-number
updates in both modes. CUDA runs the bitboard expansion and forced chains
using persistent mapped buffers.

A separate C++ square-array implementation replays every certificate from
the root. A win must give a legal move to a loss. A loss must cover every
legal move exactly once with a winning child. Leaves must be terminal.
Only finite proofs are emitted. The checker conservatively rejects repeated
board layouts with the same player to move and nonterminal positions at
99 or more halfmoves without a capture or pawn move. Input FENs are treated
as fresh roots without earlier repetition history. Draw risks, exhausted
budgets and reaching the selection depth cutoff of 256 plies yield unknown.
The solver does not certify draws.

Optional regression checks use python-chess outside the timed path. Each
backend matched 100,000 seeded positions.

```sh
python3 -m venv .venv
.venv/bin/pip install chess==1.11.2
.venv/bin/python tests/compare.py build/antichess --mode cpu --positions 100000
.venv/bin/python tests/compare.py build/antichess --mode gpu --positions 100000
head -1 cpu.jsonl > e4.json
.venv/bin/python tests/verify.py "$(head -1 tests/openings.fen)" e4.json
```

## Prior work

- [Watkins — Losing Chess](https://magma.maths.usyd.edu.au/~watkins/LOSING_CHESS/ICGA2016.pdf)
- [Antichess Tree Server](https://github.com/niklasf/antichess-tree-server)
- [perft_gpu](https://github.com/ankan-ban/perft_gpu)
- [Variant-TB](https://github.com/fairy-stockfish/variant-tb)
- [Fairy-Stockfish](https://github.com/fairy-stockfish/Fairy-Stockfish)
- [Massively Parallel Proof-Number Search](https://arxiv.org/abs/2511.10339)
- [Antichess Solution Explorer](https://antichess.onrender.com/)
