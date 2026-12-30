# Integrated trials on four GB10s

These were live integration trials with a warm library, the existing endgame index and shared CUDA services. The changing budgets, concurrent workloads, disjoint assignments and growing library prevent a controlled speed comparison. Raw observations are useful for testing the interface and identifying waste. See [the paired GPU measurements](../gpu/) for separate controlled experiments and [earlier architecture comparisons](../../../../papers/architectures.md) for CPU comparisons.

| Wave | CPU steps per task | GPU batches per worker | Tree queries | Direct GPU proof rows | New Black arms | Additional Black replies eliminated |
|---|---:|---:|---:|---:|---:|---:|
| 2 | 12 | 100 | 102,400 | 15,566 | 0 | 0 |
| 3 | 8 | 40 | 40,960 | 6,984 | 0 | 0 |
| 4 | 12 | 64 | 65,536 | 14,052 | 0 | 0 |
| 5 | 18 | 152 | 155,648 | 22,847 | 0 | 0 |
| **Total** | | | **364,544** | **59,449** | **0** | **0** |

Each wave ran four CPU tasks per worker. Queries can repeat and proofs can overlap. The table counts only the forward tree stream. The concurrent searches of gaps found by CPU jobs have separate measurements in `gpu.tsv`. Time to a new verified opening arm was unobserved in every trial. None of these counts measures how much of 1.c4 is solved.

* Wave 2 used a fixed breadth cap. On worker C the CPU jobs received 868, 53, 39 and zero of the first 960 gap slots. The next build interleaved jobs, retained history-specific fallback proofs, and joined the GPU before publishing the CPU census.
* Wave 3 also exercised bounded intermediate reconstruction. Unsupported intermediate claims remain unresolved. Large raw searches can settle many descendants without covering a parent.
* Wave 4 added earlier alternatives. The CPU produced 768 alternative moves and the scheduler returned 253 checked or nominated paths to its graphs. Wave 5 used the same mechanism, returning 141 of 768. Each selected position still needs a complete proof.
* Wave 5 was the first sustained-run round. Worker B began with 105 checked subtrees of the [b6 strategy](../b6/). The deeper [17th-move probes](../b6/duel/) came later.

## Inspect the raw measurements

Run `bash bench/deterministic/week/results/summary.sh` on Linux. Each of A, B, C and D stores wave 2 at the top level and the subsequent samples in v3, v4 and v5. The reducer verifies that the combined assigned rows equal [the census](roots.tsv) in every sample.

| File | Contents |
|---|---|
| rounds.tsv | Per-batch UTC end second, microseconds, requested positions, proof rows, replayed aliases, internal claims, shallow and fringe subsets, tree size and skips. Internal claims precede reconstruction. |
| settings | Seed, backup mode, batch width, slot caps and CUDA policy. |
| ledger.tsv | Probes, hits, history rejections and inserts for the tree. |
| gpu.tsv | CPU gap searches by escalation budget, with expansions, verified rows, requests and timings. |
| reports | Exact history, target color, initial steps, final sign, proof size, remaining gaps, graph size, hits, inserts, wave and original gap count. Hits and inserts refer to the last repair invocation, which may be a zero-step recheck. |
| switches.tsv | Job, target color, alternative moves proposed and paths returned to the graph. |
| roots.tsv | History, side-to-move sign, legal replies, White wins, Black wins and unknowns. |

[Coverage](coverage.tsv) spans all 22 White third moves. [Counts](counts) gives UTC epoch, excluded replies, Black-winning replies, unknown replies and unresolved arms among the ten active choices. The [blind report](report) and [trace](trace) are from a separate unseeded 45-step, 34-million-base-slot White run at 3.a3 a6. Its trace records history, cap, profile, scale, split height, expansions, kept pieces, pending obligations and cumulative hits. This control did not recover a proof within that budget. A [subsequent restart](../shortcut/automatic/) yielded a smaller strategy. The separate [17.Kd1](d2d1.tsv) and [17.f4](f2f4.tsv) probes also remained unresolved. They requested 85 repair steps at a base of 12.3 million slots, profile 16. The latter reached the graph guard early.

The live library also supplied a [4,888-node strategy for 3.Na3 Nf6](na3-nf6.tsv.gz) in place of the original 4,915-node tree. Alongside the two 16,171-node reductions that brings the replay total to 1,239,824 nodes across the same 112 histories. The smaller Na3 strategy came from the warm library. Its first discovery time is unknown.

## A repeated-search failure at 17.Kc2 Nd8

A separate continuation of the [17th-move screen](../b6/duel/) illustrates why a single remaining gap can be deceptive. After 17.Kc2 Nd8, the unresolved position returned by repair was the very position being searched. The [Black trace](repeated/black.trace) and [White trace](repeated/white.trace) each show 54 attempts at one history and only seven distinct combinations of history, slots, profile and scale. Once the budget stopped rising, the weighted solver kept cycling through the same profiles.

The new repair code enumerates missing moves after seven visits and redirects further work toward an unexhausted descendant. With the saved graph, a separate test library and a two-million-slot base, all twelve combinations were distinct in each [Black](repeated/new.black.trace) and [White](repeated/new.white.trace) test. These tests changed budgets and library state. They demonstrate the dispatch behavior, without establishing a speedup or a result for this position. The [regression test](../test.sh) separately requires a new child after seven visits and forbids an invented win.
