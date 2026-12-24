# CUDA Antichess

This C++23 and CUDA solver searches for a finite winning strategy in antichess.
All backends emit the same JSON proof format and run a separate square-array
verifier before reporting a win or loss. They start from the supplied position
without books, tablebases or saved answers.

## Search architectures

| CLI backend | Who selects work and updates proof numbers? | Fourth argument |
|---|---|---|
| `dfpn` | CPU depth-first proof-number search (DFPN), parallelized across root moves with OpenMP | Thread limit, default 2 |
| `native` | A persistent cooperative CUDA grid schedules, expands and propagates the tree in device memory | Descents per worker per round, default 64 |
| `hybrid` | CPU schedules root branches and updates the root. CUDA workers independently search and update subtrees | Descents per worker per round, default 64 |
| `wave` | A persistent cooperative CUDA grid compacts selected positions into queues by depth, then propagates in reverse depth order | Frontier width, default 512 |

DFPN shares a node arena and gives each worker a 65,536-entry transposition
table. Entries require full board equality, including side and en passant.
Only completed proofs can be reused. Each search starts a new cache generation.
A build without OpenMP runs DFPN serially.

The two subtree implementations assign a block to a root move. Workers skip
forced prefixes, partition the next replies among lanes and retain selected
paths between descents. A narrow branch can leave most lanes idle. The wave
implementation redistributes work every round. Each selected parent divides
its quota among the children tied for lowest proof cost. Grid barriers separate
the levels. This trades additional synchronization for more concurrent work.
The wave grid uses up to 16 blocks of 256 threads.

The subtree kernels support up to 64 moves at the two partition points.
A wider split returns unknown. Deeper expansions support up to 512 moves.
DFPN and wave support wide roots. CUDA requires cooperative launch support
and enough concurrent blocks for the grid. The GPU paths copy the used portion
of a solved tree to the CPU for verification. That transfer is included in
the timing.

## Architecture benchmark on ASUS GX10

**CPU DFPN finished first on all six solved positions.** Among the CUDA
designs, the queued wavefront solver finished first on each one. For 1.e4
it cut the persistent subtree solver's time from 182 ms to 31 ms, with the
same 242-node certificate size. DFPN took 2.37 ms.

| Opening sequence | CPU DFPN | CUDA native | Hybrid | CUDA wave |
|---|---:|---:|---:|---:|
| 1.e4 | 2.37 ms | 181.96 ms | 104.34 ms | 30.85 ms |
| 1.d4 | 3.64 ms | 116.44 ms | 117.33 ms | 68.30 ms |
| 1.d3 | 2.58 ms | 210.10 ms | 121.35 ms | 40.70 ms |
| 1.Nc3 e6 | 9.39 ms | 621.62 ms | 398.83 ms | 159.72 ms |
| 1.h4 f5 | 12.05 ms | 1,285.88 ms | 1,236.14 ms | 527.56 ms |
| 1.b4 h5 | 46.47 ms | 12,761 ms | 12,865 ms | 2,136 ms |
| 1.Nc3 | unknown | unknown | unknown | unknown |

The first five rows are medians of five trials. The last two are single
runs. The cap was 20 million stored nodes per position. Each solved position
was a win for the player to move. All 104 timed certificates passed a second
replay with python-chess. All four 1.Nc3 runs exhausted the node budget.
The [raw results](tests/gb10-architectures.csv) include the search and total
times in microseconds, expansion counts, certificate sizes and cache hits.

These settings compare implementations as a whole. They change both the
amount of work and the time per expansion. For example, on 1.b4 h5, DFPN
expanded about 294,000 positions and wave expanded 2.15 million. The GPU
kernels also share a tree allocator and must synchronize after rounds or
levels. The measurements apply to single-position latency on this GB10.

A separate cold-start 1.Nc3 trial raised the limit to one billion stored
nodes. Eight-thread DFPN expanded 87,749,873 positions in 15.28 seconds
and recorded 424,557 transposition hits. Wave at width 4,096 expanded
95,081,436 positions in 27.81 seconds. Both returned unknown. These times
measure budget exhaustion, with different search orders and expansion counts.

The [position list](tests/ladder.fen) includes three opening targets, three
continuations selected by preliminary CPU search size, and 1.Nc3 as a stress
test. The small sample and tuning on these openings limit generalization.
The primary metric is elapsed time from search reset through certificate
construction and independent C++ verification. Startup, FEN parsing and output
I/O are excluded. Each backend warms up once with 1.e4 and reuses allocated
memory. Each trial starts a fresh search. The optional second check replays
serialized proofs with python-chess outside the timed process.

Build with CUDA as shown below and install the optional regression dependency.
Run from the repository root.

```sh
build/antichess dfpn prove 20000000 2 < tests/ladder.fen > dfpn.jsonl
build/antichess native prove 20000000 64 < tests/ladder.fen > native.jsonl
build/antichess hybrid prove 20000000 64 < tests/ladder.fen > hybrid.jsonl
build/antichess wave prove 20000000 512 < tests/ladder.fen > wave.jsonl
bash tests/architectures.sh > timings.csv
head -1 tests/harder.fen | build/antichess dfpn prove 1000000000 8
head -1 tests/harder.fen | build/antichess wave prove 1000000000 4096
```

The benchmark accepts `ROUNDS`, `BUDGET` and a space-separated `CONFIGS`
list such as `dfpn/4 wave/1024`. The node budget counts tree slots. CPU cache
storage, temporary queues and host copies are additional memory.

## Earlier CPU and CUDA move-generation comparison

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
control. The original `cpu` and `gpu` modes both keep the tree on the host.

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

The CLI accepts `antichess BACKEND prove [node_limit] [setting]` and
reads one FEN per line. The JSON outcome is relative to the player to move.
In `cpu` and `gpu` modes omit `prove` to list sorted legal UCI moves. Search diagnostics go to stderr.
The default node limit is 10 million. One billion nodes requires about 20 GB
of tree storage.

## Proof semantics

Captures are compulsory, including en passant. Kings are non-royal, castling
is disabled and promotion includes kings. A player wins by shedding all
pieces or having no legal move. The original `cpu` and `gpu` modes use bitboards and follow up to 12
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
budgets or depth limits can yield unknown. DFPN and the original modes limit
selection to 256 plies. CUDA subtree workers have 128 local path slots, and
wave selection has 128 levels.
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
