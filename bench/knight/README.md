# Swiss 8.Qxa7 and 8.Qxc8

The [previous search](../qxd2/) left one gap in the proposed White strategy
after 5.Qc2 Qxd2 6.Kxd2. This CPU campaign investigated two Queen sacrifices
after 6...Ne7 7.Qxc7 Nd7.

**White wins after 8.Qxa7 Rxa7 9.b4 Rxa2 10.Rxa2 Nc5**. The best verified
plan starts with 11.bxc5. Independent replay counted 17,803,717 expanded
nodes, 135,127 positions, 64,095 White choices, height 104 and a longest
quiet run of 44 plies. The proof is nc5.dag in the archive. With the
other immediate wins from kFlow, this gives White witnesses against 20
of the 21 replies to 10.Rxa2. **10...Ba6 remains unresolved**. These are
new search results in this campaign, with no priority claim.

After 8.Qxc8 Rxc8 9.b6, White wins after 9...Rxc1 (79 nodes).
The other two captures, 9...axb6 and 9...Nxb6, remain open in our search.
Neither branch establishes the result of 6.Kxd2 or 1.c4.

The [follow-up on 10...Ba6](BA6.md) includes further White wins, counterproofs and [geometric bounds against a lone bishop](OPPOSITE.md).

The first checkpoint contains **1,641 independently checked certificates**
(1,533 White and 108 Black), including overlapping subproblems. In 2,617
recorded trials on 2,528 UCI prefixes, search workers expanded 19,643,477,687
nodes in 9,639.1 summed worker seconds. Peak per-search RSS was 8,686,080
KiB. There were 975 unknown and two rejected trials. Those figures exclude
ranking passes and duplicated work. A forward and a reverse queue briefly
overlapped in kGraphTen. We reran rows 821–861 separately, checked identical
search counts and statuses and kept only the isolation runs for those rows.

## Methods

The native ranker runs bounded DFPN with a transposition table and orders
candidate plans by outstanding Black replies. The second sort key is the
remaining disproof number of the Black child. Each selected plan is split
into independent obligations. The ranking has no evidentiary weight.
The score logs are grouped by the row in kTwo for score1 through score8
and kRank for higher numbers. Fields after that tag are move, missing
replies, total replies, disproof number, proof number, largest child
proof number, corresponding reply and root-search expansions.

The White strategy writer specializes the existing Black DAG stream.
A failed extraction at the 16-million-node cap in kFocus/1 was rerun
with DAG output and became a verified 17,694,916-node subtree in
kGraphVault/1. The array-based verifier retains cycle, clock, promotion
and en passant checks. JSON trees, Black DAGs and White DAGs are checked
separately. The independent verifier must accept the composed strategy
at the original position before it counts.

## Replay

Run from the repository root on Linux with GCC C++23, Bash, GNU tools,
taskset and GNU time. Set ARCH_FLAGS=-march=native for x86.

```sh
bench/openhunt/build.sh
bench/knight/white-dag.sh
bench/knight/replay.sh
```

The certificates TSV gives archive member, winner, expanded node count
and UCI prefix. The trials CSV uses the [opening search schema](../openhunt/).
Here graph means verified DAG for the target color. A rejected or unknown
trial is inconclusive. A certificate for a descendant establishes no result
for an ancestor unless all necessary replies are covered.

## Fresh search

Use a clean build/knight directory. Allow 11 GiB per concurrent worker
plus OS headroom. The DGX Spark runs overlapped waves on separate cores,
occasionally taking later tasks in reverse order. The scripts replay the
same task lists sequentially across waves.

```sh
CORES='0 1 2 3' bench/knight/run.sh
bench/knight/pack.sh
bench/knight/join.sh g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6
```

The last command shows gaps under 11.bxa6 marked with a question mark.
A gap indicates an unproved line in the selected strategy. Different
White plans can lead to different gaps.
