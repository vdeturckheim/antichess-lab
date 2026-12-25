# Implicit siblings in antichess DFPN

A fresh search now proves losses after **1.Nf3** and **1.f4** as well as
1.Nc3. These are independent reproductions. Both first moves were already
classified as losses in [Antichess Solution Explorer](https://antichess.onrender.com/).
The new experiments below use our own implementation and replayable strategies.
The two full-root searches received the position after White's first move,
without books, preselected moves, old search trees or endgame data.

| Root | First moves in the certificate | Expanded | Allocated | Logical dense slots | Tree nodes | Seconds |
|---|---|---:|---:|---:|---:|---:|
| [1.Nc3](../results/pressure/Nc3.json.gz) | d5 Nxd5 Qxd5 | 81,819,262 | 84,918,770 | 721,854,329 | 119,483 | 9.31 |
| [1.Nf3](proofs/Nf3.json.gz) | e5 Nxe5 Bd6 | 207,819,319 | 212,498,246 | 1,983,768,305 | 267,940 | 41.57 |
| [1.f4](proofs/f4.json.gz) | e5 fxe5 Ba3 | 568,289,875 | 579,680,714 | 5,098,106,290 | 725,026 | 109.16 |

Each row is a single observation under varying concurrent load on a
DGX Spark CPU. Use the times as feasibility observations. They include
allocation, search, extraction, independent move verification and JSON
serialization in memory. They exclude disk writes and subsequent standalone
replay. The 1.Nc3 link points to the previous release of the same opening's
strategy. Our new traversal can order defenses differently. The 1.Nf3
and 1.f4 downloads contain this experiment's original output.

The [measurements](trials.csv) retain failures. Initial runs at 640M
physical slots left all six harder openings unknown. A 700M-slot Nf3
trial with a higher material scale of 8 also failed. Budget exhaustion,
cutoffs and failed verification provide no evidence of a draw.

## What changed

[Compact DFPN](compact.cpp) stores each visited node in 20 bytes. At a
branch all unvisited children have the same strictly positive material
prior from [the pressure experiment](../PRESSURE.md). We store their
count, charge them in the parent sum and include their common cost when
finding the cheapest two candidates. When an unvisited move receives
work, enumerate it using deterministic bitboard move order and allocate
just that child. Iterating visited children newest-first and selecting
the last tied child preserves the dense algorithm's tie order. The
logical dense count includes all siblings that would have been allocated
at expansion. It can exceed the 32-bit arena index even when the live
tree fits comfortably. For 1.f4, 20 bytes per allocated slot account
for about 11.6 GB versus 102 GB for an equivalent dense tree. The
cache, verifier and serialization buffers cost extra.

Nf3 exposed a second problem. The original depth cutoff could propagate
infinite estimates in both directions, stopping the root after 342M of
640M slots. With `BLACK_DEPTH`, the search instead looks for **a finite
Black strategy**. Repeated piece placements with the same turn and
positions at the horizon are unavailable to that strategy. An excluded
edge acts as a refutation during search only. Its high tag bit propagates
to all closed results that depend on it. These cannot enter the closed
transposition table or become proof nodes. A win uses one winning
choice. A loss must cover every legal move. A transposition can cross
search depths, so the cutoff is a search parameter rather than a bound
on the final certificate length. The verifier checks the actual history
on every path, including repetition and the halfmove clock.

## Replay

From the repository root, on any CPU build providing `build/replay`:

```sh
for entry in "2 Nf3" "3 f4"; do
  set -- $entry
  gzip -dc "bench/hard-search/proofs/$2.json.gz" >"build/$2.json"
  build/replay "$(sed -n "${1}p" tests/harder.fen)" "build/$2.json"
done
```

The checker prints `win,267940` and `win,725026`. Black is to move.
The original strategies passed standalone replay on Linux and macOS.
The [strategy merger](../frontier/merge.cpp) also shortened the two
certificates separately to 260,720 and 718,069 nodes. Both shorter outputs
passed replay. These counts measure expanded trees, including repeated
subtrees. They do not establish global minimality or directly compare
to indexed position counts.

## Reproduce

Run from a clean build tree on Linux with C++23. The scripts use the
Spark's core numbering and target ARM. Run the selected roots serially
with about 40 GB available. Use `ARCH_FLAGS=-march=native` on x86.
For only the two new proofs run the two `trial.sh` lines.

```sh
bash bench/hard-search/build.sh
bash bench/hard-search/smoke.sh
BLACK_DEPTH=96 bench/hard-search/trial.sh 2 5 700000000 22 6 0
BLACK_DEPTH=128 bench/hard-search/trial.sh 3 6 1550000000 22 6 0
bash bench/hard-search/root.sh
bash bench/hard-search/prefix.sh
bash bench/hard-search/records.sh > build/hard-trials.csv
```

The trial arguments are the one-based [root row](../../tests/harder.fen),
CPU core, slot ceiling, log2 of the exact-board cache capacity, material
scale, threshold slack divisor and optional UCI prefix. Every run writes
a metadata row only when complete. An interrupted batch can resume using
the same build directory. Delete only the corresponding result files or
use a separate directory when comparing changed binaries. The original
unrestricted runs used [version one](compact-v1.cpp). Version two with
`BLACK_DEPTH` unset preserves that behavior. Zero exclusions are recorded
for version one. `pn` and `dn` describe the search frontier and can
include excluded branches. Only replay establishes a result.

## Separately guided experiments

The following experiments supply the Black replies from
[1.h4](https://antichess.onrender.com/#pgn=h4),
[1.b4](https://antichess.onrender.com/#pgn=b4),
[1.h3](https://antichess.onrender.com/#pgn=h3) and
[1.c3](https://antichess.onrender.com/#pgn=c3). For h4 and b4 we also
used the explorer's next Black move after the compulsory White capture.
No source certificates were imported. [The splitter](split.sh)
enumerates every White defense and launches separate, cold DFPN
searches. [The joiner](paths.cpp) assembles successful subtrees into a
candidate root proof. Full replay from the original FEN remains necessary.
Partial coverage counts below do not establish a root win.

| Fixed prefix | White defenses with verified Black wins | Live slots per defense |
|---|---:|---:|
| 1.h4 g5 2.hxg5 Bh6 | 1/2 | 430M |
| 1.b4 c5 2.bxc5 a5 | 20/21 | 95M |
| 1.h3 Nh6 | 15/19 | 95M |
| 1.c3 e5 | 11/21 | 95M |

The sole remaining reply after 1.b4 c5 2.bxc5 a5 was 3.c6. The search
ranked 3...Nxc6 first by minimum child disproof. A follow-up at 100M
slots per defense closed 15 of its 20 White continuations.
