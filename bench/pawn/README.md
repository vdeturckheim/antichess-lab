# Exact promotion sets and distances in antichess

A lone Black pawn faces one to six identical White knights, bishops,
rooks, queens or kings. We computed every placement on which the pawn
is on ranks two through seven. White can be anywhere else. This is
unclocked antichess, counting both turns without requiring opening
reachability. A side wins when it has no pieces or no legal move.

[Thirty material classes](results/results.csv) cover **36,293,644,800**
diagrams with turn. The mover wins 17,332,259,966, draws 1,601,292,052
and loses 17,360,092,782. The longest forced result takes 117 plies with
six White kings against a pawn and Black to move. For mixed White
material, see the [minimum promotion study](masks/).

## How to read a promotion set

A promotion set is the set of types that win for Black, allowing either
capture destination when there are two. In the [counts](results/promotions.csv),
a dash means none win. A type absent from a set may draw or lose. Rows
give one witness per material, move category and set. Counts include
left-right reflections. A blocked pawn with no captures wins by stalemate
and has no promotion to count.

All 32 sets occur on a straight push against four kings. An
[independent check](../cross-check/PROMOTIONS.md) verified all 5,470
promotion choices on the 1,092 witnesses. The separate recount reproduced
722,656,100 positions across 944 bins.

## Computation

A Black pawn either moves south, captures to a smaller layer, promotes
or has no move. Thus a game before promotion cannot repeat. For each
White count, solve Black first and then White, from rank two to rank
seven. A double step requires an empty path. No opponent can capture
en passant because White has no pawn. A White capture gives Black
the immediate win. A promotion is evaluated using the five verified
[pawnless tables](../seven/). These continuations can have cycles.

The [CUDA solver](pawn.cu) counts plies, assuming the winner minimizes
and the loser maximizes distance. A [CPU verifier](audit.hpp) builds
forward moves from a separate mailbox generator. It checks every rank,
both turns, all promotions, missing moves and overlap slots. Full counts
must equal 96 C(63,n) for each n. Files contain signed little-endian
16-bit values, positive for a win, negative for a loss, magnitude one
more than distance. Zero denotes a draw on a valid board. Reflect the
pawn onto a–d. Index by pawn rank from two, then file, then colex rank
of the White squares among all C(64,n) choices, then turn with White
first. Overlaps are zero-filled.

The [timings](results/jobs.csv) sum to 19.96 GPU seconds and 37.16 CPU
verification seconds across two workers. These include managed-memory
page movement and exclude staging, the earlier pawnless calculation,
disk writes and compression. They are phases of one algorithm. The
[hashes](results/tables.sha256) address the uncompressed files.

## Reproduce

On a GB10 with CUDA 13, OpenMP, zstd, GNU sha256sum and Cargo, start with
the [pawnless build](../seven/README.md). For the knight family run

~~~sh
mkdir -p build/pawn
/usr/local/cuda/bin/nvcc -O3 -arch=sm_121 -std=c++20 \
  -Xcompiler=-mcpu=native,-fopenmp bench/pawn/pawn.cu -o build/pawn/pawn
for t in N B R Q K;do bash bench/seven/run.sh "N$t";done
OMP_NUM_THREADS=9 bash bench/pawn/run.sh N
bash bench/pawn/collect.sh partial
~~~

Repeat for B, R, Q and K, using 12 CPU threads for those runs. Collect
without the partial argument once all five worker outputs are present.
Use a fresh build directory for each campaign. An existing CSV serves
as a completion marker. To check the published witnesses independently
follow the [Syzygy instructions](../cross-check/PROMOTIONS.md).

The [eight-man extension](EIGHT.md) adds five classes and a compact
promotion boundary with a seven-man control test.
