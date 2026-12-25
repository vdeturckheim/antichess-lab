# Many identical pieces against one

Can we solve an antichess table without storing any of its edges?
For six White knights against one Black king, **8,697,026,688** full
positions reduce to 2,399,179,776 rank slots including holes. Building
a list of all incoming edges would be expensive. Instead the GPU
generates the possible previous moves each time a state resolves.

Our first run took **31.29 seconds** to solve this seven-piece class on
a GB10 and **21.45 seconds** to verify it using seven CPU threads. The
longest win takes **86 plies**. This is unclocked play, including every
placement irrespective of opening reachability. The counts include both
turns and all reflections. There is no check or castling. Captures are
compulsory, losing every piece or having no legal move wins, and endless
play draws.

## Four public probe gaps with portable proofs

The [dated public probes](public.tsv) returned unknown for these diagrams.
Each has six White pieces on a1 through f1 and Black on g8, with White
to move. The Rust probe gives the distances using the complete tables.
The trees and shared strategies separately prove the winner under the strict path
and move-clock checks. They do not establish a lower bound on distance.

| White vs Black | Result | Strategy size |
|---|---|---:|
| N vs N | White wins in 20 plies | [493 nodes](proofs/NN.json.gz) |
| N vs K | White wins in 36 plies | [602,259 nodes](proofs/NK.json.gz) |
| K vs N | White wins in 26 plies | [3,992 nodes](proofs/KN.json.gz) |
| K vs K | White wins in 58 plies | [452,092 nonterminal positions](proofs/KK.dag.gz) |

Run **`bash bench/seven/certs/replay.sh`** to verify the shipped
strategies without a GPU or any tablebase downloads. See
[prior results and coverage](PRIOR.md) and the [certificate format](certs/).
An unanswered public query is evidence about one service at one time.

## Data

* [Census](results/results.csv) gives outcomes from the mover's perspective,
  maximum decisive distances and example FENs per material and turn.
* [Lines](results/lines.tsv) contains the Rust probe's principal variations.
  The probe checks the signed recurrence over every legal successor on
  each line. It follows one optimal defense, so a line alone is insufficient
  to certify a strategy.
* [Measurements](results/jobs.csv) include one raw run per material.
  GPU time includes state allocation, seeding, propagation, packing and
  readback. CPU verification follows. Concurrent jobs used other CPU
  threads on the same machines. File I/O and compression are excluded.
* [Checksums](results/tables.sha256) identify the exact uncompressed
  little-endian tables. We publish the generator and compact results
  in Git. A seven-piece rank file is about 4.8 GB.

## Why the reverse search works

Canonicalize the lone black piece into the a1–d4 quadrant by horizontal
and vertical reflection. Neither reflection has a fixed square. Each
position has exactly four labeled orientations. No diagonal reduction
is used, so reversing a quiet move never needs stabilizer weights.

For n White pieces sorted by ascending square with a1 numbered zero,
sum the binomial coefficients C(square[i], i+1) starting at i=0.
Add (file + 4 × rank) × C(64,n) using the transformed Black square,
then double and add the side bit (Black is 1). The signed 16-bit value
at that index is zero for a draw or overlapping pieces. A decisive value
has sign positive for a win and negative for a loss, and magnitude one
plus plies. The previous file, with n−1 pieces, supplies ranks after
Black captures. Taking the opponent's last piece always loses.

[CUDA generation](solve.cu) assigns all terminals and compulsory capture
positions first. It schedules each at its actual distance, even when
the capture leads to a long game. Every remaining live state contains
its count of quiet moves. All pieces have reversible quiet geometry.
Reverse each such move and update only parents with a live count.
A losing child resolves a parent win immediately. A winning child
decrements the count. Zero resolves a loss. Atomic transitions mark
each newly resolved parent once. Any remaining positions have a drawing
continuation and no winning move.

The [CPU verifier](verify.hpp) reconstructs the entire forward graph
from square-array rules and checks every rank including draws. It
enumerates combinations in order, updates White indices incrementally
and uses independently reflected Black moves. Each side's total must
be 64 × C(63,n). The Rust [summary](report.rs) additionally compares
outcomes and maxima against other solvers for n=2,3,4 when run on the
complete datasets.

## Reproduce a family

Run from the repository root on Linux with a GB10, CUDA 13, OpenMP,
Cargo, zstd and a clean build directory. Pair NK means White knights
versus one Black king. The driver keeps compressed ranks and validates
them before marking a pair complete. Set ARCH or NVCC for another
CUDA installation.

~~~sh
cargo build --release --locked
bash bench/seven/build.sh
OMP_NUM_THREADS=7 bash bench/seven/run.sh NK
bash bench/seven/sample.sh NK
mkdir -p build/knights
for f in build/seven/data/NK/*.i16.zst; do
  zstd -dq "$f" -o "build/knights/$(basename "$f" .zst)"
done
target/release/atlas single build/knights '6k1/8/8/8/8/8/8/NNNNNN2 w - - 0 1'
~~~

Each pair is independent. To consolidate, put each worker's .csv, .tsv,
.log and .sha256 files into a separate build/seven/lane0 through lane3
directory on one host. Compile with
`rustc --edition 2021 -O bench/seven/report.rs -o build/seven/report`.
Run that binary without arguments for all pairs, or with `partial` to
write just the completed rows and compare against the three- and four-piece
tables. This regenerates the tracked results directory.

## Completed census

All **25** ordered pairs at six against one passed the exhaustive
rank check. Counting each placement and turn, these 217,425,667,200
states split into 116,384,120,456 wins, 4,752,806,112 draws and
96,288,740,632 losses for the mover. The maximum is **118 plies**
with six kings against one. Try
`7K/K7/2K5/6K1/3k4/K7/8/5K2 w - - 0 1`. This is an unclocked
distance. It makes no claim that either player can reach that diagram
from the starting array.

The [snapshot check](results/samples.tsv) compares all 32 six- and
seven-piece queries in [public.tsv](public.tsv). All 28 known outcomes
agree. The remaining four are the independently replayable wins above.
Run `bash bench/seven/sample.sh` with the completed pair names on each
worker, collect its .samples files with its other summaries, and run
`bash bench/seven/compare.sh partial` after collecting any available
[eight-man results](EIGHT.md). Omit partial once all eight-piece samples
are available. See also [the separate color reduction](bishops/README.md).
