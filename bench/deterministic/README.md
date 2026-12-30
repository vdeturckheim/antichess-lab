# Deterministic proof search from any opening

Enter one or more **legal antichess move histories**. Get independently checked finite winning strategies, plus an explicit list of unknowns. All 20 initial moves are valid targets. [Measurements and 1.c4 results](RESULTS.md) include fixed-budget comparisons with and without Fairy-Stockfish.

The [four-worker 1.c4 experiment](week/) links the search queue, CPU repair, resident CUDA service and proof library to a single replayed opening census.

[Queue and search experiments](experiments/) include a resident CPU planner, signed proof transfer, deferred retries and live CUDA trials. The standard solver keeps its original schedule by default. To try the optional two-profile screen, set `PASSES=2 SCREEN_RATIO=32`. Screened unknowns are recorded in `deferred.txt` and can be retried with the screen disabled.

## Run on Linux

Use a C++23 compiler with C++20 string streams, GNU coreutils, Bash, xargs and gzip. The solver runs natively on CPU. No engine download, GPU or network is required.

```bash
d=bench/deterministic
w=$(mktemp -d)
b=$w/bin
bash "$d/build.sh" "$b"
PASSES=1 bash "$d/solve.sh" "$b" "$d/openings.txt" "$w/first" 2000000 3
cat "$w/first/status.tsv"
"$b/check" <"$w/first/proofs.tsv"
```

The final arguments are the maximum number of tree slots per attempt and the number of simultaneous single-threaded workers. Choose a **new** directory per run. Only consume a completed run with a COMPLETE marker. Each key starts with `x` followed by lowercase UCI moves from the initial position. For example `xc2c4b7b5c4b5d7d6` is 1.c4 b5 2.cxb5 d6. Promotion to a king uses the suffix k. The bare key x names the starting position.

* **status.tsv** records key, sign from the side to move and expanded proof size. A 1 is a win, −1 a loss. An unknown carries zero proof nodes. For a single White opening move, **1 means Black wins**.
* **proofs.tsv** stores a key and one compact JSON strategy per line. Input order is preserved. The verifier reconstructs the position from the key, including every prior position. It never relies on a supplied score, a table entry or the solver's bitboards.
* **attempts.csv** logs target color, weight, threshold slack, depth, root hint, local verdict and search counters. Search timings exclude independent replay. A candidate rejected at replay never enters proofs.tsv. Work directories retain per-task diagnostics.
* **hints.tsv** pins the move ordering to the input keys and reconstructed FENs. Reuse it with HINTS to reproduce the same order independently of engine version. Timing logs vary between runs.

## Guidance and reuse

```bash
# FISH points to a local antichess-capable Fairy-Stockfish executable.
FISH="$FISH" NODES=10000 PASSES=1 bash "$d/solve.sh" "$b" "$d/openings.txt" "$w/fairy" 2000000 3
HINTS="$w/fairy/hints.tsv" PASSES=1 bash "$d/solve.sh" "$b" "$d/openings.txt" "$w/frozen" 2000000 1
cmp "$w/fairy/proofs.tsv" "$w/frozen/proofs.tsv"
bash "$d/library/build.sh" "$w/library"
BOOK="$w/library/book.tsv" PASSES=1 bash "$d/solve.sh" "$b" "$d/openings.txt" "$w/reused" 2000000 2
```

The [book importer](library/) checks seven complete opening strategies plus 97 small 1.b4 subtrees. It verifies the full 1.b4 DAG separately. [Grafting](reuse/) also works with your own prior proofs.tsv. Source trees and destination paths must pass replay. If you combine several books with cat, alternate witnesses for one key are allowed. Complete reuse skips search and engine calls for that key in solve.sh.

[Fairy-Stockfish](guide/) is optional. Use a trusted executable advertising antichess. A single legal suggestion moves to the front of the root move list, preserving every other move and its relative order. Missing hints are represented by a dash. An invalid engine response stops the run. Ordinary-chess Stockfish and the installed ordinary-chess Maia weights have no authority over these positions.

The weighted [DFPN search](../hard-search/compact.cpp) tries to prove the mover first, then the other side. It stops a task at the first independently accepted strategy. Native passes use (material scale, slack, maximum depth) of (6,0,96), (12,4,80) and (4,16,144). A legal hint adds one guided (6,0,96) pass before these. PASSES caps that list at 1–4, default 4. At PASSES=1 there is no fallback. The tree uses 20 bytes per slot plus a fixed 18-bit transposition cache and variable certificate memory. A slot cap is distinct from a time or memory limit.

## Find the next proof obligation

```bash
HINTS="$d/results/first-hints.tsv" PASSES=1 bash "$d/round.sh" "$b" "$d/openings.txt" "$w/r1" 16 1000000 2
PREVIOUS="$w/r1" PASSES=1 bash "$d/round.sh" "$b" "$d/openings.txt" "$w/r2" 16 1000000 2
```

[frontier.cpp](frontier.cpp) enumerates each legal choice and every opposing reply. It replays known certificates and ranks candidate moves first by fewest missing replies, then by presence of checked siblings, then by the optional engine suggestion and finally by exact keys. A certified refutation retires the move. An unsafe history prevents that route from being used as a winning strategy. A missing or excluded route never counts as evidence for the opponent.

The task cap in round.sh precedes the usual slots and workers. Use zero to run only archive matching and composition. Hints here order root plans. Native searches on individual replies can return either sign. plan.tsv records task key, root, proposed move path, covered count, missing count and hint flag. PREVIOUS requires a complete checkpoint for the same ordered roots. It replays evidence.tsv and composed.tsv and skips every previously attempted key, so unresolved early tasks cannot starve later work. For a larger-budget retry, start a fresh series with the combined evidence as BOOK. [Composition](combine/) needs one losing child for a win and every legal child winning for a loss. The final result is checked from the original root. A two-ply plan prioritizes proving the mover's win. Direct solve.sh handles both directions without selecting a plan.

## Safety and tests

Mandatory captures include en passant. Kings are ordinary capturable pieces, promotion has five choices, castling is absent and having no pieces or no legal move wins. The verifier conservatively rejects a repeated nonterminal placement and turn even when en passant rights differ. It also rejects nonterminal positions at 99 quiet plies and paths beyond its 512-ply limit. This can leave some valid lines unknown. No timeout or exhausted budget establishes a draw.

```bash
bash "$d/test.sh"
bash "$d/test-check.sh"
bash "$d/combine/test.sh"
bash "$d/reuse/test.sh"
# With a local variant engine
bash "$d/guide/test.sh" "$FISH"
```

For live d6 workers only, [campaign.sh](campaign.sh) assigns roots by the existing non-overlapping seed files, skips the first two archived cohorts and carries forward verified evidence. Each batch takes 32 new tasks, two workers and two profiles with 13M slots. Use the gzipped allhits from [the public corpus test](reuse/d6.sh) and pass the binary directory, d6-48 lane, dedicated checkpoint directory, archive and absolute stop epoch. A STOP file in the checkpoint directory stops further batches. A new run in the same directory resumes committed batches under flock. The live wrapper requires the lane auditor and remapper and can stage new proof files. It never edits a live journal directly.
