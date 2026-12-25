# Strategies one move beyond the opening index

**Update** — A [larger second sweep](LAYERS.md#how-far-does-a-larger-budget-get-us)
adds 58 wins. A [third sweep](LAYERS.md#third-sweep) adds six more.
The combined screen covers 594 of 1,212 child positions.

The [survey](../OPEN-QUESTIONS.md) identified 131 named lines marked
unresolved, representing 102 distinct full FENs. We searched their
immediate continuations. From 1,377 legal moves, deduplication gave
1,212 child positions. We proved a win for the **next player to move**
in 530 of them. Each proof therefore rules out a candidate move for the
player facing the named position. We have no loss certificates at this
layer. No parent is settled by this screen alone.

The archives contain strategies generated here from scratch. Some
positions were already known or have transpositions into known play.
Read the [coverage audit](../OPEN-QUESTIONS.md) before attributing novelty.
Each certificate begins at its FEN, with the recorded halfmove clock and
no imported repetition history. The verifier regenerates all defenses,
rejects a repeated placement with the same player moving on a nonterminal
path and conservatively rejects nonterminal clocks at 99 or higher.

| Suite | Inputs | Verified | Replayed strategies |
|---|---:|---:|---|
| All legal two-ply openings | 400 | 109 | [109 certificates](results/openings/proofs.tar.gz) |
| Children below six unsettled first moves | 446 | 173 | [173 certificates](results/children/proofs.tar.gz) |
| Other children, excluding previous inputs | 766 | 357 | [357 certificates](results/ext/proofs.tar.gz) |

Each [results directory](results) contains key-to-FEN mappings, raw
per-method counters and the result of pooling proofs. Keys concatenate
UCI moves from the starting position. The [survey data](survey.tsv)
are derived from the [CC0 Lichess dataset](https://huggingface.co/datasets/Lichess/antichess-chess-openings/tree/b1da9cfda4c815fd8b2f2905336c5ee5e4f38e9f).
Deduplicated inputs are in gaps.tsv (38), more.tsv (63 further FENs)
and last.tsv (one). expand.cpp enumerates moves using the square-array
generator. We retain the first occurrence per full FEN.

## Time and coverage

Each dense method ran one process per worker and included JSON output
in the wall time. Per-root total_us ends after in-memory verification
and serialization. The standalone second replay and pooling are offline.

| Inputs | Search | Slots per input | Workers or CUDA width | Verified | Wall seconds |
|---|---|---:|---:|---:|---:|
| 400 | Weighted CPU, DGX Spark | 100M | 18 | 109 | 67.063 |
| 400 | CUDA bands, GX10 | 100M | 4096 | 106 | 246.061 |
| 446 | Weighted CPU, GX10 | 20M | 18 | 158 | 11.396 |
| 446 | Standard DFPN, GX10 | 20M | 18 | 158 | 11.543 |
| 446 | CUDA bands, GX10 | 20M | 4096 | 151 | 55.787 |

These are single throughput runs. The 400-input runs used different
hosts. Each host has 20 CPU cores, one GB10 and 123 GiB visible memory.
We also ran the compact CPU search on macOS for coverage, with 20M
visited slots, scale 8 and slack 2. It found 166 on the 446 and 357
on the 766. A compact slot reserves space only for visited children.
The two storage models permit very different amounts of search.
Unknown means no accepted proof within the attempt.

## Sharing verified subproofs

[merge.cpp](merge.cpp) interns positions across certificates at a common
root and adds any available legal edges of opposite polarity. Work starts
at terminals. A priority queue settles a winning position via its cheapest
losing child. A loss waits for every child and sums their settled costs.
Each position adds one for its own occurrence. Costs decrease strictly
along the extracted strategy, excluding circular justifications. This
minimizes expanded tree nodes within this finite induced graph before
the history check. The graph key omits clocks. The standalone verifier
must still accept the serialized result on every path.

On the 109 two-ply proofs, pooling saved 7,196 nodes against taking the
smaller input for each position, reducing 294,537 to 287,341. On the
173 first-group proofs, it reduced 1,347,666 to 1,306,294. These are
expanded strategy sizes, not counts of unique transpositions.

## Reproduction

From the repository root with the CPU tools built, replay all archives.

```sh
for suite in openings children ext; do bash bench/frontier/replay.sh "$suite"; done
```

For a fresh run, use the CUDA build with OpenMP on Linux. The example
commands use up to roughly 36 GB of tree memory. Each run name must
identify a single configuration and executable revision. Remove no files
when resuming. Finished worker files are skipped.

```sh
mkdir -p build/frontier
c++ -O3 -std=c++23 bench/hard-search/compact-v1.cpp -o build/frontier/compact
c++ -O3 -std=c++20 bench/frontier/merge.cpp -o build/frontier/merge
rustc --edition 2021 -O bench/frontier/collect.rs -o build/frontier/collect
f=bench/frontier
bash "$f/screen.sh" pressure 100000000 1 18 cpu100 "$f/openings.tsv"
bash "$f/screen.sh" bands 100000000 4096 1 bands100 "$f/openings.tsv"
build/frontier/collect openings cpu100 bands100
bash "$f/screen.sh" pressure 20000000 1 18 childpressure "$f/children.tsv"
bash "$f/screen.sh" bands 20000000 4096 1 childbands "$f/children.tsv"
bash "$f/screen.sh" dfpn 20000000 1 18 childdfpn "$f/children.tsv"
bash "$f/deep.sh" childcompact 20000000 8 8 2 "$f/children.tsv"
build/frontier/collect children childpressure childbands childdfpn childcompact
bash "$f/deep.sh" extended 20000000 8 8 2 "$f/extended.tsv"
build/frontier/collect ext extended
```

The collector verifies every input certificate again, checks for conflicting
outcomes, and replays the merged tree. Run pack.sh with a suite name and
its TSV to produce a fresh archive in the results directory.

## Deeper searches

The first pass on the named parents left all 102 unresolved.

* [38 positions](results/n1.csv) received 500M dense weighted slots,
  then 500M compact slots each with scale 6 and no slack.
* [63 further positions](results/n2.csv) received 150M compact slots
  each with scale 6 and no slack.
* 1.c3 e6 appears in the two-ply opening run.

For eight named parents with more than two legal moves and few remaining
answers we picked 19 open [continuations](critical.tsv). A 450M-slot
compact search and a one-sided 100M-slot search (scale 8, depth 96,
up to ten repacks) succeeded on the same one. See the
[focused results](results/focused/results.csv).

We then tried seven candidate moves below five of the 19 continuations.
The [95 replies](branches.tsv) yielded [80 verified wins](results/split/results.csv)
for the next player with 45M slots, scale 6, depth 96 and three repacks.
No candidate had every defense covered. A [230M-slot retry](results/splitmore.csv)
on [eight difficult replies](resolve.tsv), depth 120 and eight repacks,
still left those unknown. No slack was used in these runs.
The one-sided runs target the mover and require the newer compact.cpp.
For example, after compiling it to build/frontier/compact2, run

```sh
COMPACT=build/frontier/compact2 TARGET_COLOR=mover BLACK_DEPTH=96 REPACK=3 \
  bash bench/frontier/deep.sh branches 45000000 6 6 0 bench/frontier/branches.tsv
bash bench/frontier/replay.sh focused
bash bench/frontier/replay.sh split
```
