# Seven identical men against one pawn

We enumerated every arrangement of seven identical White non-pawns
against a single Black pawn on ranks two through seven. With both turns
there are **265,569,922,080** positions. The mover wins 127,997,156,274,
draws 8,426,111,450 and loses 129,146,654,356. The rules are
[unclocked antichess](README.md). Rooks and queens have no draws in
these classes, extending the pattern for one through six White men.

| White material | Longest finish with White to move | With Black to move |
|---|---:|---:|
| Seven knights | 90 | 91 |
| Seven bishops | 40 | 39 |
| Seven rooks | 52 | 53 |
| Seven queens | 28 | 29 |
| Seven kings | 120 | 121 |

[Counts](large/results.csv) · [Promotion sets](large/promotions.csv) ·
[Rank digests](large/tables.sha256) · [Timings](large/jobs.csv)

## How it fits

The pawn moves monotonically until promotion. A promotion can only
enter a pawnless position with White to move and the Black man on
the first rank. After reflecting files, just four anchor squares are
needed. [The slicer](slice.cpp) checks the entire input length and
converts the required distances to signed bytes, rejecting overflow.
The driver checks each uncompressed hash. This cuts the resident
promotion ranks to 1/16 of the original 16-bit tables. The main
rank file still takes 59.64 GB decimal, including overlap slots.
Current and previous layers and promotion slices need about 81 GB
before runtime overhead.

The five jobs used **195.32 GPU seconds** and **190.77 CPU verification
seconds** summed over workers. The forward CPU checker validates all
ranks against independent moves, including pawn double steps and all
five promotions. Both stages use the same packed boundary. A control
run for six bishops reproduced the unpacked rank file byte for byte
by SHA-256 and matched the CSV. Staging, prerequisite generation,
compression and post-write archive checks are outside these intervals.

## Reproduce

On Linux GB10, build the [smaller pawn layers](README.md) first.
For a given White piece, keep all five corresponding pawnless runs
through [eight men](../seven/EIGHT.md). Place their archives and digests
on the same worker. With at least 111 million free KiB on disk and
97.5 million available KiB of unified memory, run

~~~sh
c++ -O3 -std=c++20 bench/pawn/slice.cpp -o build/pawn/slice
/usr/local/cuda/bin/nvcc -O3 -arch=sm_121 -std=c++20 -DPACK_PROMOTION \
  -Xcompiler=-mcpu=native,-fopenmp bench/pawn/pawn.cu -o build/pawn/packed
bash bench/pawn/packed.sh B 6
bash bench/pawn/packed.sh B 7
bash bench/pawn/collect.sh partial large
~~~

Repeat the 7 step for N, R, Q and K after building their prerequisites.
Collect the per-job CSV, log and SHA-256 files in build/pawn/large.
Run `bash bench/pawn/collect.sh complete large` to check population
totals and promotion counts for the whole set. Use fresh directories
for regeneration. A CSV marks a completed layer.
