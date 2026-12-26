# The rook offer on c1

Follow [the 1.c4 line](../) to 17...Nxa6 18.Ne2 b2 19.Rc1. Black has exactly five captures, all promotions on c1. White must play 20.Nxc1 against every promotion. Each line reaches this position with a fresh clock.

```text
r1b5/8/np2p3/8/4P3/8/6PP/2N5 b - - 0 20
```

* **20...Bb7 loses** to 21.Ne2 Bxe4 22.h3 Bxg2 23.Nc3 Bxh3 24.Nd5 exd5. Every Black capture in the continuation is forced. White has no pieces left.
* **20...Bd7 wins given the public tables.** Eight of nine White replies lose, leaving 21.Ne2 as the only candidate for a White win. Black wins against both 21.h4 and 21.g3 by 21...Rc8. The two orders 22.g3 Rxc1 and 22.h4 Rxc1 meet in the same pawn ending. Both complete strategies pass independent replay.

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

## The remaining knight move

After 20...Bd7 21.Ne2 Rc8, nine of eleven White moves lose. The two remaining moves pose different problems.

| Continuation | Fully replayed Black wins | Remaining White moves |
|---|---:|---|
| 22.Ng1 Ba4 | 7/8 | 23.h4 |
| 22.Ng1 Ba4 23.h4 Rf8 | 6/7 | 24.h5 |
| 22.Ng3 Rf8 | 6/8 | 23.e5, 23.h4 |

The [43 strategies](proofs.list) start after the listed UCI moves from the diagram. Each is an independent local result. The [combined proof after 22.Ng3 Rf8 23.Nh1](nh1/) establishes another Black win without relying on table values. Both pawn moves lose to 23...Ba4 under the public table values.

After 23.Nh1 Bb5, six of seven White moves lose by direct replay. After 24.Nf2 Rxf2, two replies lose by direct replay and the others lead to 25...Rxg2. Black then offers the rook on g4, g5 or g6 so that White must take it. Six resulting paths reach [four distinct six-piece positions](conditional/leaves.txt) after a capture. The [probe](conditional/probe.rs) checks coverage and requires full Black wins in the [Lichess giveaway table](https://tablebase.lichess.ovh/tables/antichess/6-giveaway/). These leaves have a fresh clock. That probe was the original conditional result. Offline replay now covers all four leaves.

```sh
bash proving-c4/rc1/conditional/check.sh
```

This optional check requires Rust 1.95+, Cargo, curl and sha256sum. It downloads a 333 MB WDL file into ignored storage unless TABLE points to a local BNPPvPP.gtbw. The offline checker above validates the explicit strategies independently.

## Search log

[Four early batches](waves.csv) record the actual path suffix, FEN, search work, solver time and independent verification outcome. They account for 16,899,457,606 expansions and 7,646.63 summed solver seconds. This is a subset of the campaign. Searches ran concurrently. The same position can occur in multiple batches.

| Batch | Work unit | Arc limit per job | Verified Black wins |
|---|---|---:|---:|
| rcholes | Three unanswered White moves after 20...Bd7 | 490 million | 0/3 |
| rcleads | Black replies to those moves | 91 million | 0/57 |
| rcdeep | All White defenses to 18 selected continuations | 120 million | 76/162 |
| rcretry | All remaining defenses with altered weights and the frozen pool | 156 million | 27/86 |

Run `bash proving-c4/rc1/waves.sh rcretry 2` to reproduce a single job, replacing the batch and ID as needed. The script prints expansion, arc, generation and hit counts, search seconds, then the independent result. A search run in DAG-only mode internally skips JSON export. Its raw status field is unsuitable for deciding proof validity. Only independent replay counts here.

[The promotion study](promotions/) follows the 23.Nh1 branch beyond a tablebase leaf.

## Winning with 20...Bd7

The [earlier 20...e5 draw](direct/) sufficed to exclude a White win. Black can do better. After 20...Bd7 21.Ne2 Rc8 the two remaining knight moves both lose under the public table values.

* Against 22.Ng1, play 22...Ba4. Only 23.h4 survives the offline proofs. After 23...Rf8, only 24.h5 survives. [24...Rc8 wins](h5/rc8/) against all seven replies.
* Against 22.Ng3, play 22...Rf8. Six replies lose without tables. [23.e5](e5/ba4/) and [23.h4](h4/) both lose to 23...Ba4. Black meets 24.h4 in the first line and 24.e5 in the second with 24...Rd8, reaching the same position.

Run `bash proving-c4/rc1/coverage.sh` from the repository root on Linux with C++23, Cargo, Bash, GNU coreutils, curl, tar, gzip and xz. Set ANTICHESS_TABLES to the absolute path of a flat cache or allow downloads. The script checks White alternatives from move 16, all five promotions, the 43 local strategies, the Nh1 proof and the three winning table reductions. It then matches the remaining White replies at every junction. This proves 15.Rb3 loses to 15...axb3 conditional on the table values. The [earlier replay](direct/) remains available separately.
