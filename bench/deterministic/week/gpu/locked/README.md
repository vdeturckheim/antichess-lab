# How much can CUDA accelerate a seven-piece promotion search?

**The GPU is fast at propagating the result. Finding the starting values takes most of the time.** One Linux GB10 processed six related endgame classes for the [1.c4 Nc6 king line](../../alternatives/bc6/overlap/ne7/king/h5/). We searched for routes to favorable six-piece table entries. No opening win follows from this benchmark.

## A choice that matters

After the [h-pawn run](../../alternatives/bc6/overlap/ne7/king/h5/kg6/locked/), Black can promote to another king or to a knight. Here is one test just before promotion, after 32.Nd5 Kh6 33.Ng3.

```text
8   . . . . . . . .
7   . . K . . . . .
6   . . . . . . . k
5   . . . N p . . .
4   . . . . P . . .
3   . . . . . . N .
2   . . . . . . . p
1   . . . . . . . .
    a b c d e f g h    Black to move
```

We compared **68 legal histories** ending in ...h1=K with the same histories ending in ...h1=N. The search found a White route after the knight promotion in **57**, but after the king promotion in only **three**. In 55 the knight alone was favorable for White, in one the king alone, in two both, in ten neither. See [paired marks](data/histories.tsv) in [input order](../../alternatives/bc6/overlap/ne7/king/h5/kg6/locked/test). These are selected histories, some sharing positions. The counts are not win rates. A Black choice requires covering **every** legal promotion, including the bishop, rook and queen omitted here.

## What ran

White has a king, two knights and an e-pawn. Black has a king, an e-pawn and the promoted piece. KK denotes two Black kings, KN a king and knight. Both kings move and can be taken normally. Every row tests mandatory captures first. An unmarked state has no claim.

Each row below covers 388,260,120 labeled placements with each side to move. The identical kings occur twice in KK, giving 194,130,060 distinct KK placements. We did not test whether every placement can arise in a game. The 45, 34 and 35 labels give the ranks of the White and Black pawns.

| Pawns | Black | CPU seed, seconds | Sweeps | CPU propagation, s | CUDA propagation, s | Marked White turn | Marked Black turn |
|---|---|---:|---:|---:|---:|---:|---:|
| e4/e5 | [KK](data/pairs-times.tsv) | 40.95 | 40 | 4.00 | 0.64 | 151,695,980 | 59,071,822 |
| e4/e5 | [KN](data/kn2pairs-times.tsv) | 67.57 | 86 | 6.00 | 0.67 | 207,070,443 | 89,894,990 |
| e3/e4 | [KK](data/34-KK-times.tsv) | 41.91 | 31 | 2.67 | 0.56 | 117,710,836 | 49,766,822 |
| e3/e4 | [KN](data/34-KN-times.tsv) | 68.10 | 98* | 7.11 | 0.76 | 170,597,204 | 69,846,901 |
| e3/e5 | [KK](data/35-KK-times.tsv) | 35.41 | 22 | 1.53 | 0.33 | 131,271,392 | 55,526,796 |
| e3/e5 | [KN](data/35-KN-times.tsv) | 62.31 | 44 | 3.73 | 0.41 | 190,781,049 | 80,062,338 |

\* The [e3/e4 knight run](data/34-KN.audit) was still changing when it reached the clock limit. Five other runs observed an unchanged sweep. The e3/e5 run inherits the bounded e3/e4 answer after a Black pawn push.

The CPU and CUDA versions share the bit-parallel update. Each used the same input, in CUDA, CPU, CPU, CUDA order. Times are the means of two propagation runs each. CPU used four OpenMP threads. CUDA includes device setup, transfers and synchronization. The process times in the links also include reading the seed and writing the result. Background research continued on this machine. This small comparison measures the particular implementations and budgets above, with no estimate for a dedicated full CPU or a complete opening proof.

**Why the overall improvement is small.** The first KK run spent [114.18 s](data/seed.time) creating the seed with ordinary file access. An in-process table cache reduced that to [40.95 s](data/warm.time) in a second trial with [identical output](data/seeds.sha256). File warmth, scheduling and the cache all changed. Using that second seed time, adding the mean propagation process times gives 45.10 s on CPU versus 41.94 s with CUDA, about **1.08×**. These are sums of measurements. The isolated propagation ratio was 6.25×. Reusing seeds across searches changes the balance.

An initial [KN run](data/knight.tsv) lacked KNNvNP.gtbw. Its 19,912,925 missing lookup attempts were treated conservatively. The [repeat](data/knight2.tsv) reported none and marked 11,246,516 additional labeled positions across both turns. Missing coverage can change the search substantially.

## Recurrence and checks

* [Seed generation](seed.cpp) tests captures on a bitboard. Each ends this part of play, so the shared [Rust probe](../../../../cluster/leaf/guide.rs) can ask for WDL after the reset. Only an ordinary White win qualifies. A missing or ambiguous value never supports a claim. The 28-bit memo index records the mover, capture class and four varying coordinates within one fixed material and pawn layer. A fresh process initializes it for each run.
* [Propagation](propagate.cu) starts with the winning captures. A 64-bit word varies the second Black piece. For White a single marked successor suffices. For Black any unmarked legal successor prevents admission. With e3/e5, an unobstructed pawn push can also reset the clock and enter a previously calculated layer. The initial boundary costs one ply, followed by up to 98 reversible sweeps. Cycles cannot seed themselves.
* [Array checks](validate.cpp) independently generate moves on 250,000 sampled placements per class with both turns, plus the promotion histories. They bypass the seed cache, use the same Rust table reader and compare against the **previous** sweep. The e3/e5 checks include the reset edges. This tests the last update on samples. For e4/e5 KK we also [compared every labeled turn](data/45-KK.audit) with the [separate scalar rank calculation](../../alternatives/bc6/overlap/ne7/king/h5/kg6/locked/layer.cpp). The two methods share table labels. No six-piece play to terminal positions is checked here.
* Files store one byte identifying material and pawn layer, followed by little-endian pairs of 64-bit White and Black masks. See [layout](layout.hpp) and the direct addressing in [validate.cpp](validate.cpp). Seeds contain boundary and propagation masks. Results contain just the marked masks. The e3/e4 timing run originally used the same tag as e4/e5. After assigning distinct tags we compared every payload byte, then reran the audits. [Digests](data/layers.sha256) use the distinct tags.

## Reproduce on Linux

Use C++23, CUDA with NVCC, Cargo, Bash, GNU time and local antichess WDL files from the [Lichess archive](https://tablebase.lichess.ovh/tables/antichess/). The [73 names](data/tables) came from tracing the two e4/e5 sample checks. Full regeneration can access additional files. No third-party data is included. The build defaults to sm_121. Set CUDA_ARCH if needed.

```bash
d=bench/deterministic/week/gpu/locked
t=$(mktemp -d)
export WDL=/absolute/path/to/tables
export OMP_NUM_THREADS=4
bash "$d/replay.sh" "$t/run"
# Repeat the device and array checks on the saved files
bash "$d/replay.sh" "$t/run" --audit
```

To include the exhaustive comparison set KK_REFERENCE to the absolute path of the cut file produced by the [scalar regeneration](../../alternatives/bc6/overlap/ne7/king/h5/kg6/locked/#reproduction). Run `"$t/run/t45/seed" KK "$t/plain.bin"` and compare it with `"$t/run/t45/KK.bin"` for the ordinary file reader. The replay rejects truncated seeds, mismatched pawn layers, mismatched promotion inputs and differing digests.

The [raw files](data/) include whole process times (elapsed seconds, user seconds, peak KiB, exit), seed summaries (material, threads, placements, attempts, uncached probes, misses, internal seconds) and final audits. Concurrent cache fills can change uncached probe counts. The individual verification timings appended to the audit logs cover the array validator only.
