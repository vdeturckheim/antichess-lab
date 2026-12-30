# Smaller replay tables for safety policies

These optional Linux checkers accept the same indexed-move stream as the
[original policy checkers](../../../../../recovery/strike/nxh3/kd8/).
They are limited to **eight men at the policy root**. They verify that
the specified player can avoid defeat. A cycle is acceptable in this
safety graph and cannot certify a forced win.

The [build script](build.sh) changes storage in copies of the two
upstream programs in the build directory. The mailbox and bitboard
engines still generate moves, follow full histories, check terminal
outcomes and derive symmetry representatives independently.

* The mailbox queue stores ten bits per occupied square plus a byte for
  turn and en passant. The visited set encodes the mailbox orbit value
  for small symmetric positions with a reserved tag. That tag cannot
  match a literal board. All entries use 128 bits.
* The bitboard queue uses the [packed representation](../flat.inc)
  from the proposal experiment. The visited set stores the full
  upstream pair of occupancy and piece codes. The bitboard engine
  derives this pair from its own move generator.
* Hashes select the first slot to examine. Linear probing compares
  complete keys. Neither method uses a hash match as a proof.

Both queues hold the actual board orientation. This preserves the
meaning of the move indices. Both checkers use the existing symmetries
only for at most four men without an en passant target.

## Reproduce

From the repository root, use Linux, Bash, GNU time, zstd and a C++23
compiler with 128-bit integer support. No GPU, Rust or endgame data is
needed. Build the unmodified reference storage version first.

```sh
week=$PWD/bench/deterministic/week
nx=$week/recovery/strike/nxh3/kd8
d=$week/alternatives/bc6/joint/safety/compact
mkdir base
for v in mail bits;do
  g++ -O3 -std=c++23 -I. -Ibench/hard-search "$nx/$v.cpp" -o "base/$v"
done
bash "$d/test.sh" base measured
```

The test builds the two packed checkers into `measured/compact`. Run
`bash "$d/build.sh" fresh-bin` to build just the packed binaries.
Each takes a full `x`-prefixed UCI history and an optional `black`
argument. Omitting the argument checks White safety. Feed the
uncompressed binary policy on standard input.

The default maximum is 10,000,000 distinct states. Set
`POLICY_STATES` to an integer from 1 through 300,000,000 before
checking larger graphs. The visited array allocates
`16 * (n + floor(n / 3) + 16)` bytes at startup. The queue and runtime
use additional memory. Over-budget checks stop with an error, leaving
the result unverified. Use the reference programs for more than
eight men.

## Controls

The [endpoint suite](../../../../../recovery/strike/nxh3/kd8/test-endpoint.sh)
checks two opposing bishops on different colors. Complete cyclic
policies are accepted for both sides. It also checks an illegal move
index, truncated input, excess bytes, incorrect owner, illegal or
truncated histories, and repetition at or before the policy root.
Two histories lead to the same board, one with a single quiet ply
and the other with 99. Only the first may supply this safety root.
The 98-ply prefix passes. This follows the project's conservative
history convention.

The [test](test.sh) then accepts a 74-state strategy with a cap of 74,
rejects it with 73 or malformed limits, and shows both packed programs
reject a valid larger-material policy that the originals accept.
Finally all four programs replay the [Black certificate](../black.zst)
twice against the original 9,545,302-state record.

## Measured replay

The two [recorded runs](times.tsv) used a shared ARM64 GB10 with
GCC 13.3.0 and `-O3`. Each run reverses the ordering of the original
and packed checkers in the second round. Each mean below covers four
successful replays of the same 9,545,302-state policy. The larger
material rejection control was added between runs. The timed block
was unchanged.

| Checker | Original seconds | Packed seconds | Time reduction | Original peak KiB | Packed peak KiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Mailbox | 19.14 | 14.82 | 22.6% | 708,512 | 218,880 |
| Bitboard | 15.32 | 7.28 | 52.5% | 551,888 | 218,880 |

GNU time measured elapsed time and peak resident memory for replay only.
The measurement excludes compilation, finding the policy and decompressing
it. Other workloads and the file cache varied. The packed programs
use a 10,000,000-state capacity here. Selecting a much larger capacity
can increase peak memory even on the same certificate. These results
do not estimate the time to prove an opening.
