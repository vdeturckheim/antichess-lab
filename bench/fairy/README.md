# Fairy-Stockfish move ordering in antichess DFPN

On this sample, leave plain DFPN as the default. The Fairy-Stockfish ordering saved 0.62% of arcs but increased total elapsed time by 10%. The neural ordering saved more arcs but cost more time. All three verified exactly the same 49 of 64 positions at each of three seeds.

| Six-piece ordering | Verified trials | Total arcs | Sum of trial times | Time on verified trials only |
|---|---:|---:|---:|---:|
| Plain | 147/192 | 88,345,148 | 18.83 s | 5.46 s |
| Fairy | 147/192 | 87,795,956 | 20.72 s | 6.55 s |
| Neural | 147/192 | 83,405,341 | 39.94 s | 6.88 s |

The [64 positions](../c4gpu/leaves/sample.txt) repeat across seeds. One GB10 under concurrent research load ran all modes in rotating order. Seeds 89 and 217 ran concurrently. Times include solver invocation, hint acquisition (1.68 s total for Fairy), and independent certificate replay on success. Compilation and persistent UCI engine startup are excluded. The measurements are descriptive and include contention. No tablebases were used. Raw trials are in [seed 27](results/six.csv), [89](results/six89.csv) and [217](results/six217.csv).

The [12.Kd1 test](results/gaps.csv) used 14 paths (12 distinct FENs) from a prior search snapshot after [11...Kd8](../../proving-c4/kd8/). All three modes exhausted 3 million arcs per path without a proof. These are unknowns. Some paths have separate table-assisted evidence. The [neural model](../guidance/) activates only at six pieces or fewer. The comparison measures move ordering, without testing whether an engine can schedule a distributed campaign better.

## Reproduction on Linux ARM64

Build [Fairy-Stockfish](https://github.com/fairy-stockfish/Fairy-Stockfish/tree/4779441312a5ddfbee5e340ce46a6b95d23cd421) at the pinned commit. Run from the lab repository root.

```bash
git clone https://github.com/fairy-stockfish/Fairy-Stockfish.git build/fishpilot
git -C build/fishpilot checkout 4779441312a5ddfbee5e340ce46a6b95d23cd421
make -C build/fishpilot/src -j6 build ARCH=armv8
export FISH="$PWD/build/fishpilot/src/stockfish"
for seed in 27 89 217; do
  SEED=$seed bash bench/fairy/run.sh >"build/six-$seed.csv"
done
bash bench/fairy/white.sh build/fairy-white
COLOR=white SOLVER=build/fairy-white/solve CHECK=build/fairy-white/check \
  INPUT=bench/fairy/gaps.txt CAP=3000000 NODES=50000 \
  bash bench/fairy/run.sh >build/gaps.csv
```

The engine uses classical antichess evaluation, one thread, 16 MiB hash, MultiPV 5 and a fresh game per query. Six-piece hints cost 10,000 engine nodes each. The solver checks each supplied move against the legal list for up to 16 plies per variation. Hints only reorder generated moves. The ordering stays fixed whenever a pending list is regenerated. The proof checker consumes no evaluations or engine moves.

## Deeper search

The [paths](kd1.paths) begin at the root in [opening.txt](opening.txt). Rows 8 and 9 transpose to 1 and 2. We separately selected six remaining distinct positions and saved three-million-node UCI traces (128 MiB hash) in results/pv*. To reuse these across larger attempts, run after the White build above.

```bash
export SOLVER=build/fairy-white/solve CHECK=build/fairy-white/check
export PV_DIR=bench/fairy/results OUT=build/fairy-live
awk '$1~/^(2|5|6|7|10|14)$/' bench/fairy/gaps.txt | xargs -P6 -n7 bash bench/fairy/deep.sh
```

This exploratory run adds the longest earlier main line when the final engine output is short. It is outside the timed comparison. A verified local strategy still needs replay in its full opening history before joining a parent proof.
