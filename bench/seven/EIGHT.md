# Eight pieces on one GB10

We searched seven identical White men against one Black man, treating the
king as an ordinary piece. Both piece types range independently over
knight, bishop, rook, queen and king. Each [completed pair](large/jobs.csv)
covers **70,818,645,888** placements with turn, including all reflections.
This counts diagrams without regard to opening reachability. The [outcomes
and maxima](large/results.csv) are from the mover's perspective under
unclocked antichess. The draw rule here is infinite play. Do not infer
a 50-move result from a long unclocked win.

## Completed census

All **25 classes** passed exhaustive verification. Across 1,770,466,147,200
placements with turn, the mover has 937,149,063,468 wins, 27,162,710,164
draws and 806,154,373,568 losses. The maximum of 120 plies occurs in
seven kings against one. The [separate clock audit](../endgame-study/homogeneous/)
shows that the ordinary 100-ply limit preserves every optimal distance
in this material family when the clock starts at zero.

Of the 25 public unknowns, White wins 22, draws one and loses two.
Both losses take three plies. One has seven queens facing a knight,
the other seven kings facing a bishop. All 24 decisive samples have
offline strategies. The two additional one-ply controls agree with
the public endpoint. No benchmark involved searching for these
particular outcomes before choosing the examples.

Summing the [per-class intervals](large/jobs.csv) gives 7,157 seconds
of generation and 2,085 seconds of independent checking on two
overlapping workers. For a paired CPU and CUDA speed comparison see
[the smaller complete tables](MATCH.md).

## Four examples

The [public service](EIGHT-PRIOR.md) returned unknown on every quiet
sample we selected. That describes its coverage. We make no priority
claim. Place White on a1 through g1 and Black on g8 with White to move.

| White | Black | Optimal result | Offline evidence |
|---|---|---|---|
| Seven knights | Knight | Win in 18 | [116-node tree](proofs/8-NN.json.gz) |
| Seven knights | King | Win in 38 | [28,318 nonterminal positions](proofs/8-NK.dag.gz) |
| Seven bishops | Bishop | Draw | Color argument below |
| Seven kings | King | Win in 60 | [1,632,434 nonterminal positions](proofs/8-KK.dag.gz) |

On the bishop board, White cannot discard the four bishops on the color
opposite Black's bishop. To avoid losing, White can play b1a2, d1b3 and
f1c4. Black must take the offered bishop after each move. The remaining
colors are disjoint, so neither side can capture, and every side has a
move forever. White cannot win by stalemate either. The opposite-color
bishops always have a move or White has a compulsory capture.

## What fits

The [CUDA solver](eight.cu) uses the [smaller solver's](README.md)
reverse quiet moves and capture boundary. We widen slot indices and use
16-bit atomic state transitions. The 19,878,918,144 slots include holes
where a piece overlaps the anchor. Managed memory lets verification
reuse the signed rank array in place. Current and previous ranks plus
two event masks take about 49.5 GB decimal. The build requires additional
space for the runtime, verification, staging and archives.

GPU seconds include current-layer allocation through synchronization after
packing. CPU seconds include freeing frontier storage and checking every
canonical state by independent forward move generation. These are sequential
phases of one calculation. Neither field measures a competing CPU solver.
The runs include other work on the same machines. Checksums, compression,
disk I/O and proof extraction are outside those intervals.

[Maximum lines](large/lines.tsv) and [sample lines](large/samples.tsv)
come from a Rust reader that checks alternatives at every step.
The [rank hashes](large/tables.sha256) identify uncompressed files.
The [offline checker](certs/) requires neither the tables nor CUDA.
It proves the claimed winner, while optimal distance depends on the
exhaustive recurrence check.

## Reproduce

Start with a clean Linux build on GB10 with CUDA 13, Cargo, OpenMP,
zstd and gzip. Allow at least 100 GB of free disk for a single pair
and 80 GB of available memory. Keep the smaller ranks.

~~~sh
cargo build --release --locked
bash bench/seven/build.sh
/usr/local/cuda/bin/nvcc -O3 -arch=sm_121 -std=c++20 \
  -Xcompiler=-mcpu=native,-fopenmp bench/seven/eight.cu -o build/seven/eight
OMP_NUM_THREADS=8 bash bench/seven/run.sh NK
OMP_NUM_THREADS=8 bash bench/seven/batch.sh NK
bash bench/seven/certs/replay.sh
~~~

Replace NK with another pair for a different class. Each completed
job writes its CSV last under build/seven/large. Move the summary files
and compressed strategies from each worker into build/eight/laneN and
run `bash bench/seven/collect.sh partial` for a subset, omitting partial
for the complete set. The NN sample was exported as JSON instead of DAG.

## A rare draw

Seven rooks against one king produce [80 draws and just one cycle
up to symmetry](rare/). Every deviation has a finite refutation.
The compact certificate can be checked without CUDA or tables.
