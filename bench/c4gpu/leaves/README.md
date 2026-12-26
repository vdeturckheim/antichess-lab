# CUDA proof search on six-piece antichess leaves

The solver targets Black on either turn. It searches many roots together on the GPU, then emits a finite strategy for each candidate win. Every published result must pass the independent CPU array-board verifier. A missing result is unknown.

## Replay and reproduce

Run from the repo root. Only a C++23 compiler and shell tools are needed to check the archived sample.

```bash
p=bench/c4gpu/leaves
"$p/replay.sh"
```

The sample contains the first 64 internally generated positions from a 5,792-leaf research queue for 1.c4. This is a convenience sample. The archived unseeded run produced **35 independently replayed Black wins** (34 Black to move, one White to move). The certificates have 229 Black choices and 526 positions summed across individual DAGs, representing 582 expanded tree nodes. The remaining 29 sample positions have no verdict from this run. These leaf proofs alone establish no opening result.

For the recorded settings, use a fresh output directory on Linux with CUDA and a C++23 compiler. The default GPU target is sm_121. Set CUDA_ARCH and NVCC if needed.

```bash
p=bench/c4gpu/leaves
out=build/leaves-example
"$p/build.sh" "$out"
LEAVES_CACHE=1 LEAVES_FUNNEL=1 BITS=24 BATCH=8 "$p/run.sh" "$p/sample.txt" "$out"
wc -l "$out/done"
```

On a GB10 sharing resources with an ongoing experiment, the eight batches inspected 84,291,228 queued states in 4.835 seconds of measured search. This includes GPU initialization of each graph, data transfers for the search and propagation, and memo updates. Process startup, archive construction, export and CPU verification are excluded. Concurrent insertions and truncation can change coverage across runs. These timings cannot establish a speedup or time to verified proof.

* `sample.txt` has numeric ID, single space, full FEN. Keep the ID mapping unique and stable. Use legal antichess positions with up to six pieces and no castling rights.
* `sample.tsv` holds ID, verifier output, and comma-separated Black choice codes in the traversal order of [check-dag.cpp](../../hard-search/check-dag.cpp). The verdict is relative to the player to move. The next fields count tree nodes, unique states, choices, height and longest quiet span.
* `sample.csv` holds batch offset, roots, queued states inspected, slots discovered, requested edge words, exhausted hash probes, reverse sweeps, newly marked nonterminals, successful exports and search seconds. The same format is used for `passNNNN/csv`.

## Larger campaigns

```bash
# Optional third argument is an external done file with completed IDs in column 1.
# Later arguments are seed directories containing ID.dag under the same task mapping.
mkdir -p "$out/wins"
PASSES=4 BITS=25 BATCH=24 LEAVES_CACHE=1 LEAVES_FUNNEL=1 \
  "$p/run.sh" tasks.txt "$out" /dev/null "$out/wins"
```

Use a separate freshly built output directory for a different task file. The driver checks every DAG a second time in a separate process, then atomically installs it in wins and appends a row to done. Completed passes are skipped on restart. Increase PASSES to extend a campaign. A stop file in the output directory stops the driver between passes. A previous run's completed seeds may supply whole roots or subproofs. Separate such results from cold searches.

## Design and limits

* The graph key packs piece type, color and square in sorted base-769 digits with a side and en passant prefix. The GPU checks the full key on every hit. It uses the shared bitboard generator with compulsory capture, non-royal kings, en passant, and promotion including king.
* GPU workers expand a breadth-first queue, deduplicating across roots. Reverse sweeps mark a Black node upon finding any proven child, and a White node only if all replies are proven. A strictly decreasing height is required on extraction. A missing edge or exhausted probe never supplies a win. The CPU checks the full strategy, including repetitions, lost en passant rights and the halfmove clock. Clocks are checked at replay rather than included in graph keys, which can cost coverage.
* WIDTH defaults to zero for all Black moves. A positive width restricts Black alternatives. LEAVES_TACTICAL=1 prioritizes offers that force few replies for widths 1–4. LEAVES_FUNNEL=1 narrows the front at 44% and 74% capacity, then only checks terminal and prior values at 96%. Narrowing abandons wide White nodes in their entirety.
* LEAVES_CACHE=1 retains newly marked strategy entries in a GPU-accessible archive between batches of the same pass. An incomplete memo entry can cause an export to fail. Every reused strategy must still replay in full. Omit flags to disable them. ITERS caps reverse sweeps (default 16). Each pass shuffles with SEED + 1927 times the pass number (default SEED 379).
* Graph allocations use about 37 bytes per hash slot, with 2^BITS slots (17–27). Cache mode adds 2 GiB. Export, independent replay, seed ingestion and CUDA runtime allocations also need headroom.
