# Four-piece pawnless antichess

[Download atlas 2](https://github.com/vdeturckheim/antichess-lab/releases/tag/atlas-v2)
or browse the [census](pawnless-4.csv), [optimal lines](pawnless-4-lines.csv)
and [quiet-distance results](pawnless-4-quiet.csv).

The longest forced result we found takes **148 plies**. White has a knight
on e5, a bishop on f6 and a non-royal king on b1. Black has a king on a4.
In the game without a move clock, White wins with best play. Even when White
prioritizes reaching a capture, Black can force 143 quiet plies first.

## Probe the position

Run from the project root with Cargo, GitHub CLI and zstd. The archive is
about 217 MiB and expands to 3.32 GiB. The Rust probe runs on CPU.

```sh
cargo build --release --locked
gh release download atlas-v2 -R vdeturckheim/antichess-lab -p pawnless-4.tar.zst
shasum -a 256 -c data/pawnless-4.sha256
zstd -dc pawnless-4.tar.zst | tar xf -
target/release/atlas probe compact '8/8/5B2/4N3/k7/8/8/1K6 w - - 0 1'
target/release/atlas check compact | diff - data/pawnless-4-lines.csv
```

Supply exactly four pieces, both sides present, no pawns, no castling or
en passant, and a fresh halfmove clock. The probe accepts reversed colors.
It reports an unclocked outcome from the mover's perspective and one optimal
line in UCI coordinates. A draw has no distance or line. The printed quiet
run belongs to that line only.

## What the counts mean

We enumerated all 175 three-against-one and 120 two-against-two material
classes up to exchanging the players' material. Each row counts every
nonoverlapping placement of the named pieces once for its listed turn.
Identical pieces are interchangeable. Board reflections and rotations count
separately. No reachability filter was applied. The totals exclude captured
subsets, which are stored in each table for use during play.

| Outcome for mover | Positions |
|---|---:|
| Win | 3,301,635,398 |
| Draw | 388,379,336 |
| Loss | 2,041,076,786 |
| Total | 5,731,091,520 |

Captures are compulsory and kings have no royal privileges. The player
who loses all pieces or has no legal move wins. Infinite play draws. The
winner minimizes plies to termination and the loser maximizes them.

### How long can the defender avoid a reset?

In six classes a decisive position takes at least 100 plies. For these
classes we reran retrograde analysis with a different objective. Start
with the original outcome of every position. Terminals and positions with
a mandatory capture now have distance zero. The winner minimizes the
number of quiet moves to either boundary while preserving the win. The
defender maximizes it. The capture itself is excluded. An earlier terminal
also stops the count. For all other classes the original winning strategy
already gives an upper bound below 100.

| Material | Largest quiet distance | Positions requiring at least 100 quiet plies |
|---|---:|---:|
| NBKvK | 143 | 448,648 |
| NKKvK | 101 | 104 |
| NNQvK | 93 | 0 |
| NBQvK | 93 | 0 |
| BRKvK | 89 | 0 |
| RQKvK | 89 | 0 |

The **448,752** positions above are candidates for studying draw rules.
The tables do not adjudicate draw claims, repetition histories, or clocks.
Do not use their unclocked wins as certificates under a move limit.

## Reproduction

The Cargo driver invokes nvcc and uses the existing CUDA kernels and C++
OpenMP verifier. With CUDA 13, GCC and nvcc on PATH, run the following
from the repository root. Raw tables require about 21 GB of disk space.

```sh
export OMP_NUM_THREADS=20
cargo run --release --locked -- generate tables
shasum -a 256 -c data/pawnless-4-raw.sha256
target/release/atlas quiet reset BRKvK NBKvK NBQvK NKKvK NNQvK RQKvK
LC_ALL=C sort reset/quiet.csv | diff - <(LC_ALL=C sort data/pawnless-4-quiet.csv)
```

For a subset, append space-separated names to `generate tables`. Each run
writes a fresh summary CSV in its output directory. To reproduce the
four-way split, assign rows of `atlas classes` to workers by one-based row
number modulo four. Workers 0–2 ran on DGX Sparks and worker 3 on an ASUS
GX10. The [timings](pawnless-4-generation.csv) cover one CUDA run per class,
including initialization of ranks, convergence checks and transfer back
to CPU. Their sum is 230.7 GPU-seconds. Allocation, verification, packaging,
and transfer between machines are outside those timings.

The GPU computes synchronous fixed points. A C++ verifier checks every
valid rank using a separate square-array move generator, piece lookup and
successor encoder. It shares the input decoder with the generator. The
quiet pass also checks that all outcome signs are unchanged. The Rust
checker recomputes all alternatives along the 590 selected lines and
checks the full-material placement counts. This release used GPU generation
and CPU verification. The older `atlas` generator mode also computes CPU
ranks for direct differential tests.

## Storage

The [original format](README.md#file-format) applies to raw files. Three
against one uses slots White, Black, White, White. Within each color use
N, B, R, Q, K order. The compressed representation retains only first-slot
digits 0, 1, 2, 3, 9, 10, 11, 18, 19, 27 and 64 in each block of 65.
These cover the a1–d1–d4 triangle and absence. Transform the entire board
to minimize the first square across the eight symmetries and any identical
copies, then reorder identical pieces. The Rust probe does this directly.

To compare restored bytes with the hashes recorded on each generation host,
run these commands with enough space for the raw files.

```sh
target/release/atlas unpack compact tables
shasum -a 256 -c data/pawnless-4-raw.sha256
```

To pack a raw table, build `c++ -std=c++20 -O3 atlas/pack.cpp -o pack`
and run `./pack < tables/NBKvK.i16 > NBKvK.tri`.
