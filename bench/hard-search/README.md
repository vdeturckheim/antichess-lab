# Implicit siblings in antichess DFPN

A [separate staged search](STRATEGY.md) also establishes a Black win
after **1.b4**, with a [complete 2.96 MB strategy](proofs/b4-whole.dag.gz).

A fresh search proves losses after **1.Nf3**, **1.f4** and **1.h4** as well as
1.Nc3. These are independent reproductions. All three first moves were already
classified as losses in [Antichess Solution Explorer](https://antichess.onrender.com/).
The new experiments below use our own implementation and replayable strategies.
The three full-root searches received the position after White's first move,
without books, preselected moves, old search trees or endgame data.

| Root | First moves in the certificate | Expanded | Allocated | Logical dense slots | Tree nodes | Seconds |
|---|---|---:|---:|---:|---:|---:|
| [1.Nc3](../results/pressure/Nc3.json.gz) | d5 Nxd5 Qxd5 | 81,819,262 | 84,918,770 | 721,854,329 | 119,483 | 9.31 |
| [1.Nf3](proofs/Nf3.json.gz) | e5 Nxe5 Bd6 | 207,819,319 | 212,498,246 | 1,983,768,305 | 267,940 | 41.57 |
| [1.f4](proofs/f4.json.gz) | e5 fxe5 Ba3 | 568,289,875 | 579,680,714 | 5,098,106,290 | 725,026 | 109.16 |
| [1.h4](proofs/h4.json.gz) | g5 hxg5 Nh6 | 908,692,545 | 953,482,139 | 6,104,419,341 | 1,102,997 | 244.69 |

Each row is a single observation under varying concurrent load on a
DGX Spark CPU. Use the times as feasibility observations. They include
allocation, search, extraction, independent move verification and JSON
serialization in memory. They exclude disk writes and subsequent standalone
replay. The 1.Nc3 link points to the previous release of the same opening's
strategy. Our new traversal can order defenses differently. The 1.Nf3,
1.f4 and 1.h4 downloads contain this experiment's original output.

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

In 1.h4 the full-root trial selected **2...Nh6** after 1...g5
2.hxg5. Its continuation 3.gxh6 Bxh6 4.Rxh6 Rg8 differs from
[the explorer's 2...Bh6](https://antichess.onrender.com/#pgn=h4_g5_hxg5).
The guided experiment below investigates that other choice. The
[opening index](https://perpetualcheck.com/antichess/openings.php)
attributes the original 1.h4 g5 solution to Nagorko in 2000. No priority
claim is made for our continuation.

## Replay

From the repository root, on any CPU build providing `build/replay`:

```sh
for entry in "2 Nf3" "3 f4" "4 h4"; do
  set -- $entry
  gzip -dc "bench/hard-search/proofs/$2.json.gz" >"build/$2.json"
  build/replay "$(sed -n "${1}p" tests/harder.fen)" "build/$2.json"
done
```

The checker prints `win,267940`, `win,725026` and `win,1102997`. Black is to move.
The original strategies passed standalone replay on Linux and macOS.
The [strategy merger](../frontier/merge.cpp) also shortened the three
certificates separately to 260,720, 718,069 and 1,099,638 nodes. All three shorter outputs
passed replay. These counts measure expanded trees, including repeated
subtrees. They do not establish global minimality or directly compare
to indexed position counts.

## Reproduce

Run from a clean build tree on Linux with C++23. The scripts use the
Spark's core numbering and target ARM. Run the selected roots serially
with about 50 GB available. Use `ARCH_FLAGS=-march=native` on x86.
For only the three new proofs run the three `trial.sh` lines.

```sh
bash bench/hard-search/build.sh
bash bench/hard-search/smoke.sh
BLACK_DEPTH=96 bench/hard-search/trial.sh 2 5 700000000 22 6 0
BLACK_DEPTH=128 bench/hard-search/trial.sh 3 6 1550000000 22 6 0
BLACK_DEPTH=112 bench/hard-search/trial.sh 4 7 2100000000 23 6 0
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

## Alternative Black strategy after 1.h4

The [second certificate](proofs/h4-Bh6.json.gz) uses 2...Bh6. After
3.Rxh6 Nxh6 4.gxh6 we selected 4...Kf8, the lowest child disproof
after 350M slots. That choice also appears in the
[explorer](https://antichess.onrender.com/#pgn=h4_g5_hxg5_Bh6_Rxh6_Nxh6_gxh6).
A first split closed 16 of 18 White moves. Raising the budget and changing
the threshold proved a seventeenth. Further splitting the last defense
5.c4 c5, then 6.b4 cxb4, left only 7.c5. A fresh worker found the win
starting 7...b3 in 308,221,471 expansions. The 56 completed leaf
certificates used 671,886,825 expansions collectively, excluding failed
probes and move selection. We checked the assembled tree again from
the opening. This strategy spans 1,181,930 nodes and at most 72 plies.
The independent 2...Nh6 strategy has 1,102,997 nodes and at most
74 plies. Neither establishes an optimum.

```sh
gzip -dc bench/hard-search/proofs/h4-Bh6.json.gz > build/h4-Bh6.json
build/replay "$(sed -n '4p' tests/harder.fen)" build/h4-Bh6.json
```

## A failed search suggestion

After 1.h3 Nh6 2.f3 we tried 2...g5, which the 340M-slot probe
had ranked first by the smallest child disproof. The candidate fails
to **3.f4!**. White can force a win in at most 32 more plies from the
position after 2...g5. A direct search from that position supplied a
[634-node proof](proofs/h3-g5.json.gz). The
[explorer](https://antichess.onrender.com/#pgn=h3_Nh6_f3) gives
2...e6 and its [2...g5 page](https://antichess.onrender.com/#pgn=h3_Nh6_f3_g5)
returned no continuations when checked. Absence from this explorer
does not establish novelty.

```sh
fen='rnbqkb1r/pppppp1p/7n/6p1/8/5P1P/PPPPP1P1/RNBQKBNR w - g6 0 3'
gzip -dc bench/hard-search/proofs/h3-g5.json.gz > build/h3-g5.json
build/replay "$fen" build/h3-g5.json
echo "$fen" | TARGET_COLOR=white BLACK_DEPTH=96 build/compact 5000000 18 6 0 build/h3-white.json
build/replay "$fen" build/h3-white.json
```

The `TARGET_COLOR` option chooses which side must find a finite strategy
when `BLACK_DEPTH` is set. The default is Black. The cutoff variable
retains its original name for reproducibility.

## Reclaiming memory

[Repacking](repack.hpp) is optional. When the arena fills, it removes
unused alternatives of closed wins, drops strategy details of opponent
wins and retains all open search paths. Closed results whose details have
been removed carry an exclusion tag and cannot enter the verifier or the
cache. Exact cache entries whose nodes survive are remapped. The index map
costs four extra bytes per slot during a collection. Each subsequent
search resumes its still live root estimates. The workflow stops if a
collection saves under 5% of slots or its collection limit is reached.

A 150M-slot Nf3 run reclaimed space twice, leaving 96,198,389 and
81,481,681 live slots at collection. It verified a 267,913-node strategy
after 210,159,322 expansions. Evicting old cache entries can change the
resulting certificate. The cap limits simultaneous slots, not total work.

```sh
fen=$(sed -n '2p' tests/harder.fen)
echo "$fen" | BLACK_DEPTH=96 REPACK=8 build/compact 150000000 22 6 0 build/collected.json
build/replay "$fen" build/collected.json
```

## Extending partial coverage

The [fixed candidate lists](deeper.lines) and [next splits](drill.lines)
use estimates from incomplete cold searches. The [guided probes](guided.lines)
use three further public opening hints from
[1.h3 Nh6 2.c3](https://antichess.onrender.com/#pgn=h3_Nh6_c3),
[1.h3 Nh6 2.f3](https://antichess.onrender.com/#pgn=h3_Nh6_f3), and
[1.c3 e5 2.Nh3](https://antichess.onrender.com/#pgn=c3_e5_Nh3).
The [next candidates](next.lines) use the ratio of child proof to
disproof. [The planner](assemble.sh) rejects Black alternatives with
a verified White refutation. It records all still missing defenses under
each chosen strategy. [Iterated splitting](iterate.sh) adds one level of
Black choices and evaluates every legal White reply to each move with a
fresh worker. Its priority estimate is a heuristic. Only complete
replayed roots and explicitly identified replayed subpositions count.

For the independent full-root repacking experiments run
`bash bench/hard-search/recycle.sh` serially with about 45 GB available.
Temporary relocation storage is included in this recommendation.
To launch additional cold searches on the missing replies, use
`CORES="2 4 10 11" BLACK_DEPTH=100 bench/hard-search/iterate.sh 1 3 110000000 5`
after the guided trial script. This schedules three more rounds for 1.b4.
Each round writes its chosen Black moves and the remaining White defenses
under `build/runs/wave-*`. Scripts use GNU xargs and taskset on Linux.

### Further rounds

[Five additional hints](alternatives.lines) come from the public explorer's
analysis of [4.Ba3](https://antichess.onrender.com/#pgn=b4_c5_bxc5_a5_c6_Nxc6_Ba3),
[6.Bxe7](https://antichess.onrender.com/#pgn=b4_c5_bxc5_a5_c6_Nxc6_d3_g5_Bxg5_Nb4_Bxe7),
[6.Kxf2](https://antichess.onrender.com/#pgn=b4_c5_bxc5_a5_c6_Nxc6_g4_Qb6_Na3_Qxf2_Kxf2),
[3.c4](https://antichess.onrender.com/#pgn=h3_Nh6_f3_e6_c4) and
[2.Qa4](https://antichess.onrender.com/#pgn=c3_e5_Qa4).
The [archived rounds](waves/) freeze the other candidate moves for
reproduction. Waves 1–8 targeted 1.b4, waves 10–12 targeted 1.h3 and 1.c3.
Each wave can split a single unresolved line into many. The number of
unresolved leaves can increase even as more defenses are proved.

```sh
# Continue from the root.sh and prefix.sh runs above.
CORES="0 1 2 3" bench/hard-search/waves.sh
bench/hard-search/records.sh >build/hard-trials.csv
build/inventory tests/harder.fen build/hard-trials.csv
```

The [inventory](inventory.csv) deduplicates [ordinary cold trials](trials.csv)
by position, turn, en passant square and halfmove clock. Distinct positions
can include both an ancestor and its descendants. Each solved row reflects
a successful standalone replay. A position is unresolved if none of its
trials returned a verified answer. Separate experiments with repacking or
an imported strategy pool are excluded from this tally.

## Sharing strategy fragments

The [importer](import.cpp) checks Black-winning JSON trees again before
building a read-only memory-mapped [pool](seed.hpp) of exact boards, each
with a pointer into the underlying proof. On collision the larger subtree
wins the slot. For the same board we keep the smaller tree. Full board
comparison prevents hash collisions from establishing a win. The pool
omits the halfmove clock and history. Every strategy using it must pass
fresh verification from the new root. An incompatible graft can therefore
waste a trial. The binary pool is disposable and host-specific.

The [1.h4 test](pool-h4.sh) starts over from the opening with 20M slots,
a 2^20 local cache and depth parameter 72. It has no prescribed first
move. The full pool uses [56 previously checked leaves](pool4.rows) of
the 2...Bh6 strategy. The two ablations remove one proof apiece. All
[three repeats per condition](pool4.csv) produced identical node counts.

| Preloaded leaves | Expansions | Pool hits | Median seconds | Outcome |
|---|---:|---:|---:|---|
| None | 19,840,296 | 0 | 5.551 | Unknown |
| All 56 | 399,677 | 434 | 0.505 | Black win |
| Omit 3.gxh6 | 402,198 | 432 | 0.556 | Black win |
| Omit 7.c5 | 19,713,261 | 766 | 4.482 | Unknown |

Both successful conditions yielded 1,181,872 verified nodes. The times
include internal verification but exclude standalone replay and all prior
work to solve, check and index the fragments. The host ran concurrent
searches. This is a coverage sensitivity test. One missing difficult
branch defeated the strategy even with many more cache hits.

```sh
# From the same Linux build directory after the guided trials.
bash bench/hard-search/smoke-pool.sh
bash bench/hard-search/pool-h4.sh
bash bench/hard-search/pool-test.sh
bash bench/hard-search/retry.sh
```

For 1.b4 the [first pool](pool5.rows) used 312 previously replayed
subtrees. With 440M slots, a 2^22 cache, depth parameter 110 and up to
six collections, the root stayed unresolved after 484,046,885 expansions
and 48,780 pool hits. The matching cold run stayed unresolved after
530,760,421 expansions. Both stopped when the second collection recovered
less than 5% of space. The amounts of work differ, so neither time
supports a speedup claim.

## Coverage and repetition after 4.Nh3

The eleven waves and earlier ordinary searches totalled **79,403,992,662
expansions**. Across 2,593 trials we saw 2,531 distinct positions, proving
2,043 Black wins and one White win. The remaining 487 positions had
no independently verified outcome in these trials. The separate
[full-root and pooled runs](pooled.csv) include unsuccessful repacked
searches of 1.b4, 1.h3 and 1.c3 after 1.89, 0.96 and 1.47 billion
expansions, respectively. All three openings remain incomplete here.

After **1.b4 c5 2.bxc5 a5 3.c6 Nxc6**, 15 of 20 White fourth moves
had direct proofs. The [follow-up](retry.sh) reused [733 completed
strategies](retry5.rows) from 1.b4 searches across the five outstanding
choices. The pool contained 1,677,066 nodes and 641,680 occupied slots.
It produced no result for 4.Ba3, 4.d3, 4.g3 or 4.g4. For 4.Nh3 it reached
a candidate after 609,363,012 expansions and 14,294 hits. Replay rejected
the candidate at a repeated position.

A separate build adds a [shortcut pass](shortcut.hpp) after finite tree
extraction. Whenever a position recurs along a path, a strictly smaller
subtree at the same position and with the same outcome may replace its
ancestor. An expired en passant right is compatible only if the full
legal move lists agree. The rewrite preserves the incoming move and
decreases the number of reachable nodes. It can never close a proof by
pointing back to an ancestor. Clock claims and the entire repaired tree
still undergo strict checks. The **same search** with 39 shortcuts yielded
a replayed [288,865-node Black win](proofs/b4-Nh3.json.gz), bringing that
split to 16/20 fourth moves. The [test](shortcut-test.cpp) exercises an
artificial four-ply detour, en passant and the clock rule.

```sh
# After build.sh, waves.sh and retry.sh.
c++ -O3 -std=c++23 bench/hard-search/shortcut-test.cpp -o build/shortcut-test
build/shortcut-test >build/shortcut.json
build/replay "$(head -1 tests/ladder.fen)" build/shortcut.json
PREFIX=repair SOLVER=build/graft-repair bench/hard-search/retry.sh g1h3 4
# Include the previous recycle.sh and pool-test.sh runs for this ledger.
bench/hard-search/pooled-records.sh >build/pooled.csv
```

### Three strategies for one position

The warm proof uses **9...Rh3** after 4.Nh3 g5 5.Nxg5 Qc7 6.Nxf7
Qxh2 7.Rxh2 Kxf7 8.Rxh7 Rxh7 9.d3. For a controlled comparison we
froze the solved sibling trees from the earlier splits. We searched
the position after each selected Black ninth move from scratch using
[compare9.sh](compare9.sh). The
[public strategy](https://antichess.onrender.com/#pgn=b4_c5_bxc5_a5_c6_Nxc6_Nh3_g5_Nxg5_Qc7_Nxf7_Qxh2_Rxh2_Kxf7_Rxh7_Rxh7_d3)
supplied **9...Nh6**. It took 727,234 expansions to prove the resulting
position. Its 7,112-node proof produces an
[18,978-node strategy](proofs/b4-Nh3-Nh6.json.gz) after 4.Nh3.
The corresponding **9...Rh3** trial took 288,122,474 expansions for
190,799 nodes, giving [202,665 nodes](proofs/b4-Nh3-Rh3.json.gz) with
the same siblings. The differing Black choice alone changes the size
of these complete strategies by more than tenfold.

```sh
fen='r1bqkbnr/1p1ppppp/2n5/p7/8/7N/P1PPPPPP/RNBQKB1R b - - 1 4'
for n in b4-Nh3 b4-Nh3-Nh6 b4-Nh3-Rh3;do
  gzip -dc "bench/hard-search/proofs/$n.json.gz" >"build/$n.json"
  build/replay "$fen" "build/$n.json"
done
bash bench/hard-search/compare9.sh
```

## Checking fourth moves

[The fourth-ply experiment](FOURTH.md) asks how often off-strategy
Black moves still win after 1.b4 c5, 1.h3 Nh6 or 1.c3 e5.

[Layered search and the complete 4.g4 certificate](LAYERED.md) extend
coverage after 1.b4 c5 2.bxc5 a5 3.c6 Nxc6.
