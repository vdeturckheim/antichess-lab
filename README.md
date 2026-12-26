# AntichessLab

This C++23 and CUDA solver searches for a finite winning strategy in antichess.
The original search backends emit JSON proofs and run a separate square-array
verifier before reporting a win or loss. They start from the supplied position
without books, tablebases or saved answers. Separate experiments below
use tablebases and compact DAGs with independent replay.

## Research campaign

**[Six opening searches, a last-queen theorem and five-man records](bench/ROUND3.md)** · [Try the unique rook sacrifice](bench/fourpaths/puzzle/README.md)

[Practical sacrifice rules and 76 opening drills](bench/minimum/PLAY.md) · [Follow-up research report](bench/ROUND2.md)

**[Every subset of ten capture promotions can win](bench/pawn/captures/MIXED.md).**
Choose any combination of the ten legal moves of a lone Black pawn
capturing either way on the last rank. There is a diagram where exactly
those moves win. At most six White non-pawns suffice.
[All 1,024 minimum examples](bench/pawn/captures/ordered.csv) · [Campaign report](bench/FINAL.md)

[Seven-rook draw cycle](bench/seven/rare/) · [Eight-man promotion audit](bench/cross-check/PROMOTIONS.md#eight-man-extension) · [Complete 1.b4 strategy](bench/hard-search/FOCUS.md) · [Proof-size trade-offs](bench/hard-search/TRADEOFFS.md)

[Candidate discoveries](bench/CANDIDATES.md) · [All 32 promotion sets](bench/pawn/masks/) · [Clock thresholds](bench/endgame-study/THRESHOLDS.md) · [Five-piece census](bench/five/)

[183 certified draws and a stalemate classification](bench/fortress/README.md) · [Bishop endings](bench/seven/bishops/README.md)

[Campaign log](bench/INTERIM.md) · [Seven pieces](bench/seven/README.md) · [Eight pieces](bench/seven/EIGHT.md) · [Matched opening benchmarks](bench/frontier/MATCH.md)


[Opening survey](bench/OPEN-QUESTIONS.md) · [Hard opening proofs](bench/hard-search/README.md) · [594 child wins](bench/frontier/README.md)

The compact search reproduces the losses after 1.Nf3, 1.f4 and 1.h4.
The continuation archive rules out moves below named unresolved lines.
Those parent questions remain separate.

* [A minimum 23-node stalemate proof](bench/minimum/README.md) improves a
  [25-node strategy](bench/EXTENDED-AUDIT.md).
* [A clock puzzle](bench/endgame-study/FIVE.md) has one winning king
  sacrifice plan among 23 legal first moves.
* [Five-piece distances](bench/five/README.md) includes two GPU algorithms,
  CPU checks and a Rust probe.

## A verified opening proof

After **1.Nc3**, Black can force a win starting with **1...d5**. A single
material-weighted CPU worker found the strategy from scratch in 11.34
and 13.18 seconds on the GX10. This reproduces a known opening result.
[Download the certificate](bench/results/pressure/Nc3.json.gz) or
[inspect the search experiments](bench/PRESSURE.md).

```sh
gzip -dc bench/results/pressure/Nc3.json.gz > build/Nc3.json
build/replay "$(head -1 tests/harder.fen)" build/Nc3.json
# win,119483
```

## Endgame atlas

[Atlas 2](https://github.com/vdeturckheim/antichess-lab/releases/tag/atlas-v2)
covers all 295 pawnless four-piece material classes. The longest unclocked
forced result takes 148 plies. A separate search found 448,752 decisive
positions where the defender can force at least 100 quiet plies before
a capture or terminal. [Probe a FEN with Cargo or reproduce the census](data/FOUR.md).

[Atlas 1](data/README.md) covers every pawnless two-against-one class.
In two bishops against a king, the longest decisive result rises from
6 plies with same-colored bishops to 47 with opposite-colored bishops.

## Where CUDA pays off

On the ASUS GX10, use CPU search for openings and CUDA for bulk
endgame generation. The [material-weighted search study](bench/PRESSURE.md)
compares a multicore CPU race with two CUDA schedules. Four CPU workers
cut the combined time on six tuning positions from 62.1 to 16.2 ms.
On 80 separate positions the race missed two baseline proofs at equal
total capacity. Use a larger budget for coverage.

```sh
head -1 tests/ladder.fen | build/antichess pressure prove 20000000 4
OMP_NUM_THREADS=20 build/ranked 2000000 50 pressure < tests/ladder.fen
```

Earlier experiments used standard DFPN. Across twelve
400-input samples, ranked CPU search averaged **130.53 verified results
in 901 ms**. Searching the remaining roots concurrently on CUDA gave the
same average in 1,000 ms. Full CPU search reached 131.75 in 1,939 ms.

[Nsight profiling](bench/PROFILE.md) shows why single-position latency
suffers. On 1.e4 CUDA negamax processed twice as many expansions per
second as CPU DFPN but expanded 17 times as many positions.

See the [extended comparison](bench/CAMPAIGN.md) for other budgets,
four-ply tests, the single-position GPU sweep and five downloadable proofs.

### Screen many positions on CPU

The ranked executable accepts a FEN per line or a tab-separated key and
FEN, including the halfmove clock. It emits one JSON result per input in
the same order. The example gives each root up to four million slots and
keeps the most promising half of unresolved inputs for the second pass.
Skipped inputs remain unknown. Use the regular solver for a required root.

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --target ranked replay
OMP_NUM_THREADS=20 build/ranked 4000000 50 <tests/complement.tsv >build/screen.jsonl
bash tests/replay.sh "$PWD/build/replay"
```

### Full four-piece generation benchmark

On the same GX10, the symmetry-reduced CUDA solver beat the multicore Rust
solver on all 295 material classes. Summing four-trial medians gives **6.93 s
on CUDA versus 23.60 s on CPU**, a 3.41× speedup. Every generated rank
matched the published atlas. These times cover in-memory generation and
transfer to the host. Verification runs separately.

[Methods, raw trials and reproduction](bench/README.md) include the ARM NEON
comparison and a 20-core control. The earlier experiments below use a white
rook and knight against a black bishop,
adding a black non-royal king for the four-piece case. The material was
chosen to keep captures inside the indexed set without pawn promotions.

### Complete retrograde sweeps

| Material | Valid states including captured subsets | CPU, 20 threads | CUDA | Speedup |
|---|---:|---:|---:|---:|
| RN vs B | 524,544 | 17.04 ms | 3.14 ms | 5.4× |
| RN vs BK | 32,546,816 | 1,232 ms | 474 ms | 2.6× |

Both implementations use the same synchronous fixed-point algorithm.
Each slot stores a win or loss with distance to a terminal. Unresolved
cycles draw at convergence. These are fresh positions without a prior
repetition or halfmove clock. Each piece has 65 possible locations including
absence. The valid counts exclude overlaps and the empty board. CPU and GPU
arrays matched exactly on each trial. An independent square-array pass
verified each state's outcome and distance against its legal successors.
The four-piece table contained 20,212,852 wins, 10,462,524 losses and
1,871,440 draws. These counts include both turns and terminal states.

Times are medians of three warm runs including initialization of the ranks,
convergence checks and GPU output transfer. The common exhaustive validation
pass runs separately. Each build is an in-memory experiment. A saved table
could be reused by either solver. The observed saving of about 0.76 seconds
per four-piece build applies to this algorithm and material class.

### Independent proof batches

Each batch contains 16,384 distinct random placements with all pieces
present, generated using seed 341. CPU runs independent single-thread DFPN
searches across 20 threads. CUDA gives each root a private subtree worker.
Both use the native C++ checker to replay and serialize each completed proof.
Times below include all attempts, including those returning unknown. CUDA
keeps trees in device memory and extracts only certificate branches for
the host checker. Medians use five warm trials, alternating execution order.

| Pieces | Node limit per root | CPU verified | CPU ms | CUDA verified | CUDA ms |
|---:|---:|---:|---:|---:|---:|
| 3 | 512 | 13,735 | 6.77 | 13,656 | 6.79 |
| 4 | 512 | 13,163 | 9.16 | 11,960 | 8.12 |
| 3 | 4,096 | 14,728 | 17.89 | 14,129 | 23.94 |
| 4 | 4,096 | 13,541 | 23.58 | 13,432 | 28.52 |
| 3 | 16,384 | 15,793 | 34.56 | 14,751 | 77.92 |
| 4 | 16,384 | 13,755 | 62.88 | 13,632 | 98.31 |

At the shallow four-piece limit CUDA verified about 2.5% more proofs per
second but left 1,203 additional positions unresolved. CPU won on verified
throughput in the other five cases. Every position solved by both methods
had matching outcomes. These tests measure bounded searches on two fixed
material classes, with a single sample per class.

Memory placement changed CUDA performance substantially. For four pieces
at 4,096 nodes, using mapped host memory for every tree took 465 ms.
Device trees with a full copy took 50.76 ms including about 23 ms for
the copy. Certificate extraction reduced total time to 28.52 ms.

[Raw throughput trials](tests/gb10-throughput.csv) include warm-up trial
zero and 10-thread controls. To reproduce with CUDA 13 on SM 121, run these
standalone experiments from the repository root.

```sh
mkdir -p build
nvcc -std=c++20 -O3 -arch=sm_121 -Xcompiler=-fopenmp src/retrograde.cu -o build/retrograde
nvcc -std=c++20 -O3 -arch=sm_121 -Xcompiler=-fopenmp tests/independent.cu -o build/independent
export OMP_NUM_THREADS=20
for pieces in 3 4; do
  build/retrograde "$pieces"
  build/independent "$pieces" mapped
  build/independent "$pieces" copy
  for limit in 512 4096 16384; do
    build/independent "$pieces" compact "$limit"
  done
done
```

## Search architectures

| CLI backend | Who selects work and updates proof numbers? | Fourth argument |
|---|---|---|
| `dfpn` | CPU depth-first proof-number search (DFPN), parallelized across root moves with OpenMP | Thread limit, default 2 |
| `pressure` | CPU workers race independent DFPN searches with different cost models and split the slot budget | Workers, default 4, maximum 10 |
| `native` | A persistent cooperative CUDA grid schedules, expands and propagates the tree in device memory | Descents per worker per round, default 64 |
| `hybrid` | CPU schedules root branches and updates the root. CUDA workers independently search and update subtrees | Descents per worker per round, default 64 |
| `wave` | A persistent cooperative CUDA grid compacts selected positions into queues by depth, then propagates in reverse depth order | Frontier width, default 512 |
| `graph` | CUDA wavefront with shared positions and reverse updates to incoming edges | Frontier width, default 512 |
| `tickets` | Parallel CUDA selection and last-child propagation with device certificate extraction | Frontier width, default 4096 |
| `burst` | CUDA wavefront with bounded local DFPN | Frontier width, default 4096 |
| `branches` | Independently scheduled blocks share root priorities | Lanes per move, default 128, maximum 256 |
| `offers` | Ticket ties favor moves onto attacked squares | Frontier width, default 4096 |
| `negamax` | Tickets choose minimum child disproof at every ply | Frontier width, default 4096 |
| `material` | CUDA negamax weights open leaves by remaining pieces | Frontier width, default 4096 |
| `bands` | CUDA material search groups costs by highest set bit | Frontier width, default 4096 |
| `counter` | Negamax selection with the sacrifice tie-break | Frontier width, default 4096 |
| `adaptive` | Negamax selection with a variable lane budget | Maximum width, default 4096 |

Standard DFPN shares a node arena and gives each worker a 65,536-entry transposition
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
DFPN, wave and graph support wide roots. CUDA requires cooperative launch support
and enough concurrent blocks for the grid. The timing includes transfer of the
solved tree or extracted strategy to the CPU for verification.

## Architecture benchmark on ASUS GX10

### All 400 positions after one move per side

The [dynamic queue experiment](bench/QUEUE.md) reproduced all 82 CPU proofs
in 527 ms on shuffled two-ply openings. On a new three-ply sample it missed
three CPU proofs and a smaller CPU budget matched its coverage count.

The [batch experiment](bench/BATCH.md) measures throughput with up to
400 simultaneous trees. The following results measure individual searches.

The [priority experiment](bench/PRIORITY.md) improved GPU coverage from
55 to 69 verified proofs at one million slots per position. Single-thread
CPU DFPN proved 79 and still finished first in every paired median
comparison. The [initial benchmark](bench/OPENINGS.md) also covers the
wavefront and graph implementations.

### Sharing positions on the GPU

The `graph` backend extends the wavefront search with a GPU-resident directed
acyclic graph. It interns selected positions at equal ply, checking both
colors, all piece bitboards, side to move and en passant after hashing.
The depth restriction prevents back edges. Eight failed probes fall back to
a private node. A worker can expand a forced chain locally before its
intermediate positions are indexed.

One task per shared position proceeds each round. During the reverse sweep
it publishes its child range and proof numbers to every linked incoming
edge, preserving each move. Inactive ancestors refresh when selected.
The first task to claim a position supplies its quota, so scheduling can
change work and proof size. Proof numbers can count shared descendants more
than once. The verifier replays the unfolded strategy on each path, including
draw checks. History-dependent failures return unknown.

Graph hits count newly linked edges. DFPN hits count reused closed proofs.
The same slot limit allows different memory footprints. Graph reserves an
extra 80-byte key and 16-byte link per slot on GB10 plus up to 32 MiB of
hash slots. At 20 million slots that is roughly 1.95 GB of extra storage.

#### GX10 results

In a [ladder rerun](tests/gb10-graph.csv) at width 512, sharing reduced
median verified latency on 1.d4 from 67.83 to 27.88 ms and on 1.d3 from
40.21 to 27.56 ms. It cost time on 1.e4 (30.59 to 36.70 ms) and 1.Nc3 e6
(158 to 169 ms). CPU DFPN won all six solved positions. The Provari pilot
overlapped this run, so we repeated the most promising continuation in
isolation.

**1.b4 h5**, five warm trials per configuration, 20 million slots per trial.
Times include C++ verification. Every certificate also passed python-chess
replay outside the timer. [Trial data](tests/gb10-graph-focus.csv)

| Backend | Verified wins | Median time to proof |
|---|---:|---:|
| CPU DFPN, 2 threads | 5/5 | 47.98 ms |
| CUDA graph, width 4096 | 5/5 | 485.20 ms |
| CUDA graph, width 512 | 5/5 | 1,312.16 ms |
| CUDA wave, width 512 | 5/5 | 2,134.17 ms |
| CUDA wave, width 4096 | 0/5 | unknown |

Graph at width 512 ranged from 799 to 1,744 ms. At width 4096 it used
6.86–7.33 million slots where wave exhausted all 20 million. Sharing can
change which proofs fit in memory at a fixed slot cap. CPU was still about
ten times faster than the fastest tested GPU configuration on this position.

#### External coverage pilot

On [Provari's 100 antichess e3 positions](https://github.com/aiorla/provari/blob/v0.8.0/data/antichess-e3-v1.jsonl),
DFPN (2 threads), graph and wave (width 4096) each returned 100 unknowns
at two million slots. [Provari 0.9.0](https://github.com/aiorla/provari/releases/tag/v0.9.0)
with its antichess network, two threads, 256 MB and one second per position
proved ac-e3-0066. Its own checker accepted the proof. All five configurations
above still returned unknown on that position at 20 million slots. Graph at
width 512 recorded 1.89 million hits without finding a proof. High reuse
alone does not predict success.

The [pilot data](tests/gb10-e3.csv) measure coverage under different limits.
The first row includes startup for our modes. Provari reports search time
separately from checking. Runs overlapped and no tablebases were supplied.
These data cannot establish relative speed or reproduce a long-budget score.

Run the following from the project root with Provari on PATH, its antichess
network installed and a fresh output directory.

```sh
CONFIGS="graph/512 wave/512 dfpn/2" bash tests/architectures.sh
curl -fsSL https://raw.githubusercontent.com/aiorla/provari/v0.8.0/data/antichess-e3-v1.jsonl -o suite.jsonl
jq -r .fen suite.jsonl > suite.fen
provari bench suite.jsonl --variant antichess --threads 2 --seconds 1 \
  --workers 1 --memory 256 --proofs proofs --out results.jsonl
provari check proofs/*.pvr
for config in dfpn/2 graph/4096 wave/4096; do
  mode=${config%/*}
  build/antichess "$mode" prove 2000000 "${config#*/}" < suite.fen > "$mode.jsonl"
done
{
  head -1 tests/ladder.fen
  for i in 1 2 3 4 5; do sed -n '6p' tests/ladder.fen; done
  sed -n '66p' suite.fen
} > focus.fen
for config in dfpn/2 graph/4096 wave/4096 graph/512 wave/512; do
  build/antichess "${config%/*}" prove 20000000 "${config#*/}" < focus.fen > "${config%/*}-${config#*/}.jsonl"
done
```

### Original four-way comparison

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
wave and graph selection have 128 levels.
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
