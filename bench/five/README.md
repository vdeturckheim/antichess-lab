# Exact pawnless five-piece distances

This experiment computes **unclocked** distance to termination for every
placement in a material class, including after captures. A win minimizes
plies, a loss maximizes them, and endless play draws. Positions have no
castling rights, en passant or royal kings. The [clock study](../endgame-study/FIVE.md)
is a separate computation. A long unclocked win can become a draw under
a move clock.

## Completed census

All **875** material classes passed exhaustive verification. Across
714,798,000,000 placements with turn, the mover has 405,410,416,180 wins,
35,949,158,112 draws and 273,438,425,708 losses. The longest forced result
is a 176-ply White win in NKKvRK.

~~~text
7K/6K1/8/8/8/8/8/rk1N4 w - - 0 1
~~~

* [Outcome counts and maximum witnesses](results/results.csv) include both turns.
* [Measurements](results/jobs.csv) cover 805 bitmap and 70 sweep jobs.
  Solving took a combined 2,635 seconds and checking 8,329 seconds,
  summed over overlapping jobs with different thread counts.
* [Checksums](results/tables.sha256) refer to decompressed ranks.
  [Rust probe traces](results/lines.tsv) follow 1,750 maximum witnesses.
  The [homogeneous calculation](../seven/) also matched every five-piece
  count and maximum on the 25 shared classes.

To regenerate traces, run `bash bench/five/lines.sh metadata archives output`
per worker, pointing to its CSV and checksum directory, its zstd directory
and a fresh output directory. Concatenate the resulting TSV files and
sort with `LC_ALL=C sort`. Columns give material, turn, FEN and probe output.
Regenerate counts with the summary command below.

## Generate and probe one table

On a GB10 with CUDA 13, OpenMP and a C++20 host compiler, use these
commands from the repository root. Each binary table is 785,427,500
bytes. The fast reverse graph needs tens of GB of GPU-accessible memory.
The sweep uses two rank arrays and less memory. Both include CPU verification.

```sh
bash bench/five/build.sh five graph
FIVE_MASK=1 build/five/graph NBKKvK build/five/NBKKvK.i16
cargo build --release --locked
target/release/atlas probe5 build/five 'N7/8/2B5/8/8/7K/5K2/2k5 w - - 0 1'
```

Expected outcome is win in 152 plies. The probe accepts either color
orientation with five pieces, at least one on each side and a fresh
clock. It checks the rank recurrence for every legal move along one
optimal line. After a capture it continues in the same file.

## Index and verification

There are 350 four-versus-one and 525 three-versus-two classes after
color exchange. The larger side is listed first, with each side sorted
in NBRQK order. Each side-to-move has 357,399,000,000 full placements
across the 875 classes, counting rotations and reflections separately.
This follows from choosing five of 64 squares, selecting one or two of
them for Black and assigning one of five piece types to each square.
We make no claim about reachability from the starting array.

The [sweep implementation](five.cu) chooses the last piece unique on
its side as an anchor. If none exists it labels one of the black copies
and divides the full census by the labeling multiplicity. Put the anchor
in slot zero and sort the other slots by side then type. Reflect the
anchor into the a1–d1–d4 triangle. The ten squares are a1, b1, c1, d1,
b2, c2, d2, c3, d3 and d4. Bucket 10 means captured. A diagonal anchor
has weight four and the other squares have weight eight because both
reflected versions on the residual diagonal are retained.

Sort non-anchor copies of identical men by square after transforming.
The four other squares are base-65 digits with a1=0, h8=63 and absence=64.
The first non-anchor digit varies fastest, then the other three, then
the triangle bucket. Within a placement White to move comes first.
The byte offset is four times the placement index plus twice the turn.
Little-endian signed 16-bit ranks store positive wins and negative losses,
with magnitude equal to plies plus one. Zero on a valid board means draw.
Overlapping, empty and out-of-order entries also store zero.

The CPU checker regenerates every stored position's successors with
square-array rules and a second orientation map. A winning rank must use
the shortest losing child. A losing rank needs every child to win and
uses the longest. A draw must have a drawing continuation and no winning
move. Terminal ranks are checked directly. All full placement totals
must match the multinomial counts. The checker shares the initial index
decoder with generation. The Rust probe implements its own indexing and
move generation.

## GPU schedules

* The sweep rereads every position in each round, writing a separate
  result array. A finite rank is assigned the first time a win or loss
  can be established.
* [Reverse search](graph.cu) builds a predecessor list per child with
  two move-generation passes and a Thrust prefix sum. Each losing child
  resolves all its predecessors as wins. Each winning child decrements
  its predecessors' remaining choices. A zero count resolves a loss.
  Processing one distance layer at a time preserves exact ranks.
* The default reverse search appends states to a queue. With FIVE_MASK
  set, separate win and loss bitmaps schedule the next layer by position
  index. This changes memory access order. It preserves the recurrence.

Compare all three with `bash bench/five/compare.sh NBKKvK NBKvNK NNNvBB NBRQvK`.
The script checks identical raw SHA-256 and CSV output. NNNvBB exercises
the labeled-anchor fallback. GPU times include data structure construction
and final readback. Verification and compression times are separate.

## Distributed runs

[classes.txt](classes.txt) lists the tasks in dispatch order. The workers
share only a local coordinator directory, never a search tree. Stage
the repository at ~/antichess-lab on each host and build its binaries.
Run one [dispatcher](dispatch.sh) per host from the same coordinator.
For example, with a host alias set up in SSH configuration, use
`bash bench/five/dispatch.sh myhost worker1 five 6`.
To use bitmaps, copy the graph executable to build/five/bitmap on that
worker and create the empty file build/five/use-mask. Per-job logs record
the actual method. The optional last two arguments are a CPU list and a
mirror flag. With mirroring enabled an archive moves from the worker to
the coordinator only after the decompressed checksum matches.

Each completed class gets a CSV, log and SHA-256 digest. The raw table is
compressed with zstd. On interruption check for a running worker before
releasing its specific claim. The completed marker is written last.
The summary validates the complete material set and totals.

```sh
rustc --edition 2021 -O bench/five/summary.rs -o build/summary5
build/summary5 build/report5
```

## Matched CPU and GPU measurements

Each class ran three times per solver on one ASUS GX10. Both build a
reverse graph, propagate exact ranks and call the same independent
20-thread CPU checker. The [multicore baseline](cpu.cpp) uses OpenMP,
thread-local lists and atomic remaining-edge counts. The GPU processes
bitmaps in index order. Both include building the graph in solving time.
Columns are medians in seconds. The last two columns also include startup,
verification, raw file output and process teardown.

| Class | CPU solve | CUDA solve | CPU through exit | CUDA through exit |
|---|---:|---:|---:|---:|
| NBKKvK | 4.92 | 2.49 | 7.45 | 5.36 |
| NBKvNK | 10.23 | 4.17 | 14.85 | 9.25 |
| NBRQvK | 11.52 | 6.34 | 16.26 | 11.55 |
| NNNvBB | 2.72 | 1.15 | 3.78 | 2.63 |

Median end-to-end speedup spans **1.39–1.61×** for these four classes.
Only one solver ran at a time, with the other campaigns on this host
paused during the matched block. CPU ran first in rounds one and three.
All 24 runs reproduced the exact rank bytes of the CUDA sweep.
Outside this block a single GPU comparison (trial zero) measured sweep,
queue and bitmap times. For NBKvNK they took 42.88, 37.89 and 4.25 s.
Concurrent opening work was possible during that comparison.

[Measurements](timing.csv) include host process peak RSS in KiB where
available. RSS misses device allocations. The bitmap implementation
allocates about 16 bytes per indexed state for offsets, rank and counts,
half a byte for bitmaps, four bytes per edge, two bytes per packed rank
and another two for host output. At 3,597,641,682 edges that is about
20.9 GiB, excluding allocator overhead and temporary scan storage.
The CPU peak for NBRQvK was about 19 GiB. Graph storage grows with the
number of legal moves even when many of them share a destination.

To reproduce on an otherwise idle host, build the two binaries above,
then run these commands in a clean build directory. They require
GNU time, g++, OpenMP and a CUDA toolkit. Measurement excludes SHA-256,
compression and the later Rust line audit.

~~~sh
classes='NBKKvK NBKvNK NNNvBB NBRQvK'
bash bench/five/compare.sh $classes
bash bench/five/matched.sh $classes
bash bench/five/timing.sh
~~~
