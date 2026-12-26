# A unique king sacrifice on the Swiss line

**White wins only by 26.Ke4** in this position.

    6n1/P3k3/8/2P2p2/3K4/7N/6PR/5B2 w - f6 0 26

The [previous checkpoint](../BA6.md#another-obstruction-on-the-11g5-branch) gives the opening prefix and excludes the other 24 moves. The one-sided exclusion of 26.g4 does not determine whether that move loses or draws. The paired search here completes the positive half of the argument. This is a descendant of 1.c4 and does not settle its parent opening. No priority claim.

All 16 winning streams in this bundle start with d4e4. Black must take the king with 26...fxe4. Rebuilding a strategy over the union of verified positions and choosing moves to minimize expanded node count gave a replay with 1,946,671,868 expanded nodes, 76,344 distinct positions, 40,764 White choices, height 102 and 49 consecutive quiet plies at most. The smallest single input had 2,026,361,167 nodes. No global minimality claim.

## A controlled search experiment

The [material bounds](../material/) are cheap enough to apply at expansion. The [guard](../guard.hpp) checks the lone enemy bishop, opposite bishop, pawn-file mask, material count and promotion budget. A hit closes a branch only as a failure of the White proof objective. It supplies no winning edge. The independent replay has no such shortcut and checks ordinary antichess rules, clocks and cycles from the root FEN.

| 62,000,000 slots per trial | Plain DFPN | Same DFPN with geometric guard |
|---|---:|---:|
| [No strategy pool](paired-62000000.csv) | 0/16 verified | 0/16 verified |
| [With frozen strategy pool](paired-pool-62000000.csv) | 0/16 verified | 16/16 verified |

An additional [242,000,000-slot no-pool trial](paired-242000000.csv) with three concurrent pairs gave 0/16 in each arm. This larger budget did not replace the pool here.

The pooled guard's median elapsed time to verified proof was **3.37 seconds**, with a range of 1.67 to 7.28 seconds. Its 16 trials made between 4,162 and 68,848 cuts. The pooled baseline's median time to exhaust its budget was 17.95 seconds. No baseline proof time was observed, so no speedup ratio follows. Peak recorded search RSS was 4,437,888 KiB for the pooled baseline and 3,911,808 KiB with the pooled guard. Shared mappings count toward process RSS.

This is one deliberately selected test position. The geometric rule was developed on this branch. A preliminary paired trial with order 593 and the same pool had already succeeded with the guard before this 16-order study. The frozen index was built before that success but contains information from earlier searches on these positions. Its 20,052 input streams covered 5,263,855 distinct states with 4,061,596 occupied hash slots. Reuse and geometry together worked well here. The sample is unsuitable for general CPU versus GPU or opening-wide comparisons.

Each paired worker ran both arms consecutively on the same pinned CPU, alternating which arm came first. At 62 million slots, six pairs ran concurrently on an ARM64 GB10 host, sharing resources with other searches. Slots, order key, 21 hash bits, discount 1, scale 6 and slack 1 matched within each pair. Worker elapsed time covers solver launch, search and independent verification where a strategy was emitted. Timing excludes pool construction and compilation. Incomplete roots emitted no partial certificates in the paired tests. A timeout or cap is unresolved.

## Independent replay

For the positive half, run from the repository root on Linux with Bash and GCC supporting C++23. No strategy pool is required. The replay checks the claimed outcome and all five proof statistics for each stream. It rebuilds and independently verifies the union strategy in `build/knight/k26.dag`.

```bash
bench/knight/white-dag.sh
bench/knight/pair-replay.sh
```

For uniqueness, also run the [short exclusion check](../BA6.md#replay). The two archived reports use the same FEN and clock.

## A small search reproduction

Run `bench/knight/mini.sh` from the repository root for a separate, reduced experiment. It reads only the [preceding checkpoint](../ba6/), builds a 19-bit index using 535 checked White strategies below 26.Ke4, and starts fresh searches of the parent with and without the guard. The parent proof is absent from those inputs. This intentionally supplies related subproofs and does not measure a cold search.

With 6,200,000 slots and order 593 the baseline exhausted its capacity. The guarded search used 5,742,788 slots, reported 8,399 geometric cuts and wrote `build/knight/mini-bounded.dag`. Replay counted 73,967,175,871 expanded nodes, 71,250 positions, 38,289 choices, height 126 and longest quiet run 59. Proof size and states visited can differ when the index changes.

## Recreate the searches

Start with the [previous fresh search](../BA6.md#fresh-search), preserving its individual rows. The raw strategy table is host-native and is regenerated. The index tag identifies White explicitly. The scripts cache completed rows, so use a fresh output directory for new timings. These commands require GNU time, taskset and GNU xargs.

```bash
set -euo pipefail
export LC_ALL=C
d=build/knight
s=bench/knight
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
{
  cat "$d/pool2.list"
  for i in $(seq 1 116);do cat "$d/cGraph$i/"*.row;done
} |awk '$1~/\.dag$/'|sort -u >"$d/pool4.list"
"$d/pack-white" "$start" 25 "$d/pool4" <"$d/pool4.list"
"$s/harvest-build.sh"
"$s/bounded.sh"
c++ -O3 -std=c++23 "$s/guard-test.cpp" -o "$d/guard-test"
"$d/guard-test" "$s/material/stock.csv" "$s/material/distinct.csv"
export CORES='0 4 8 9 16 18'
"$s/pairs.sh"
PAIR_POOL=1 "$s/pairs.sh"
CORES="0 4 8" PAIR_CAP=242000000 "$s/pairs.sh"
"$s/pair-replay.sh" --pack
```

The guard test covers 430 stalemate witnesses and ten fixtures in both file orientations. The merged replay is independent of this test.
