# The rook offer on c1

Follow [the 1.c4 line](../) to 17...Nxa6 18.Ne2 b2 19.Rc1. Black has exactly five captures, all promotions on c1. White must play 20.Nxc1 against every promotion. Each line reaches this position with a fresh clock.

```text
r1b5/8/np2p3/8/4P3/8/6PP/2N5 b - - 0 20
```

* **20...Bb7 loses** to 21.Ne2 Bxe4 22.h3 Bxg2 23.Nc3 Bxh3 24.Nd5 exd5. Every Black capture in the continuation is forced. White has no pieces left.
* **20...Bd7 is unresolved.** Eight of nine White replies lose, leaving 21.Ne2 as the only candidate for a White win. Black wins against both 21.h4 and 21.g3 by 21...Rc8. The two orders 22.g3 Rxc1 and 22.h4 Rxc1 meet in the same pawn ending. Both complete strategies pass independent replay.

The [replay table](replay.csv) gives one row per certified Black win. The largest by state count is 21.h4, with 25,342 unique states and 2,667,059,744 nodes when shared continuations are unfolded. These figures count strategy size, not work performed during search. The [verifier](verify.cpp) checks the prefix from the initial board, all promotions, the forced line against Bb7, the benchmark positions and the submitted Black strategies.

## What made the difference?

We revisited 16 positions after 20...Bd7. Each had resisted an earlier 120-million-slot search. This is a deliberately selected, correlated sample of the first 16 retries in a list prioritized by low proof number. Some retry outcomes were already known when the comparison was designed. The experiment diagnoses this branch only.

| DFPN divisor | Prover move policy | Cold | Reusing 100 checked strategies |
|---|---|---:|---:|
| 1 | All | 1/16 | 10/16 |
| 3 | All | 1/16 | 9/16 |
| 3 | All captures, quiet offers plus enough moves to retain at least six | 1/16 | 1/16 |

[Raw measurements](results.csv) count independently replayed wins at 65 million arc slots per trial. Each divisor discounts contributions to a sum beyond its largest term. The selective variant applies only to the proving side and uses approximate offer detection for ordering. A cap or failed selective search is inconclusive. All successful outputs face the full legal move generator during replay.

The frozen [pool](seed.list) contains 24 strategies from the first investigation and 76 from searching deeper positions. It contains 79,972 distinct states before packing. Pool construction, prior searches and compilation are excluded from the measurements. The question is how much the same work budget can recover once related proofs are available. Search uses a 21-bit mixed transposition index, 20-bit closed cache, reset layer 21, order 27, scale 6 and slack 2. Four workers ran concurrently on a GB10 ARM64 CPU with unrelated research jobs sharing resources. Each measured interval includes independent replay on success. Peak solver RSS includes mapped pages.

In a [follow-up](index.csv), changing just the pool index in the divisor-one configuration raised coverage to **13/16**. The default address can cancel White pawns in the first XOR. Mixing the White occupancy separately and including en passant recovered IDs 4, 6, 7 and 8 but lost ID 5. The move permutation and live search table kept their original addressing in this comparison. Exact board comparisons remain mandatory. The new index is experimental.

## Reproduce on Linux

Run from the repository root with Bash, GNU utilities, GNU time and a C++23 compiler. Set ARCH_FLAGS=-march=native on x86-64.

```sh
bash proving-c4/rc1/verify.sh
WORKERS=4 bash proving-c4/rc1/compare.sh
WORKERS=4 bash proving-c4/rc1/index.sh
```

The first command needs no search. It verifies the strategies, compares replay counts and rechecks all frozen inputs. The two optional searches write build/rc1/results.csv and build/rc1-index/index.csv. Timing and RSS vary. No external tablebase or GPU is required.
