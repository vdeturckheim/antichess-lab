# Searching during graph refresh

Each CUDA worker used to wait for the CPU to rebuild the proof graph. The optional [wrapper](overlap.sh) takes 64 active paths from the previous snapshot and searches them concurrently with that rebuild. It uses the existing bands128 kernel with a three million node budget per position. The [selector](spare.cpp) uses low proof or disproof numbers, path length, side and remaining legal alternatives. It skips previously attempted extra paths and positions with a recorded search over 180,000 expansions. A small proof number is a scheduling hint only.

## Verification and failure handling

The CUDA job writes into a private staging directory. A separate invocation of the array-board checker replays every returned JSON tree. A malformed tree rejects the batch. After the regular refresh finishes, the wrapper checks for matching paths and full FENs that remain unresolved. It links accepted files into the next round without overwriting existing files. The next regular refresh checks them again and replays any joined strategy. A position can be solved by a concurrent search, so a staged result need not be imported. The normal scheduler can also choose one of these keys before the next refresh. Any claimed opening proof still needs replay from the intended root with its history.

## Reproduce on a GB10

Use a private, stopped [adaptive](adaptive.sh) worker with the existing search and lift binaries, a single writer and the work directory on the same filesystem as the worker. The wrapper skips the extra search below 42,000,000 KiB available memory or 5,000,000 KiB free disk. Run from the repository root with the worker directory in WORKER.

```bash
p=bench/c4gpu/early
bash "$p/test-overlap.sh"
g++ -std=c++20 -O3 -mcpu=native "$p/spare.cpp" -o "$WORKER/spare"
cp "$p/overlap-audit.awk" "$WORKER/"
test ! -e "$WORKER/lift.base" && cp -p "$WORKER/lift" "$WORKER/lift.base"
install -m755 "$p/overlap.sh" "$WORKER/lift"
```

Resume the regular worker with its original settings. Create spare.stop in the worker directory to bypass extra jobs. From that directory after the next refresh, inspect the first batch.

```bash
read -r run main_ms tail_ms imported <spare-runs/timing
cat "$run/result" "$run/log"
awk -F '\t' -f overlap-audit.awk "$run/imported" latest.tsv
```

The timing file gives the batch directory, concurrent main refresh duration in milliseconds, elapsed milliseconds from its completion through import, and imported count. The tail excludes initial setup and any slowdown from resource contention. The audit counts solved keys and immediate parents with joined proofs. A joined parent alone does not establish which worker caused the join.

## First live batch per worker

| Worker | Expanded | CUDA ms | Main refresh ms | Tail ms | Checked imports / 64 | White wins | Joined parents |
|---|---:|---:|---:|---:|---:|---:|---:|
| A | 17,167,920 | 1356.62 | 11558 | 178 | 34 | 33 | 0 |
| B | 13,624,474 | 1316.56 | 11437 | 324 | 35 | 34 | 1 |
| C | 16,507,174 | 1579.70 | 9897 | 176 | 40 | 40 | 1 |
| D | 17,819,602 | 1720.36 | 7852 | 174 | 26 | 26 | 0 |

The next completed snapshots showed all 135 imported keys solved. These are selected local positions, with no claim of novelty or measured reduction in time to solve the opening. The two immediate joined parents use the imported moves e7c8 (Black wins) and a7e7 (White wins). The standalone checker returned win,1941 and win,2294 respectively. Replay from the repository root with these commands.

```bash
p=bench/c4gpu/early
tmp=$(mktemp -d)
g++ -O2 -std=c++20 tests/replay.cpp -o "$tmp/replay"
gzip -dc "$p/overlap-black.json.gz" >"$tmp/black.json"
gzip -dc "$p/overlap-white.json.gz" >"$tmp/white.json"
"$tmp/replay" '5b1r/2k1nppp/P3p3/8/6P1/4P2N/R2K1P1P/2B2B1R b - - 0 16' "$tmp/black.json"
"$tmp/replay" 'N2k1br1/R3np2/4p1pp/2P5/8/8/3KPPPP/2B2BNR w - - 0 16' "$tmp/white.json"
```

On a separate 462,165-position snapshot, the first extra batch solved 28/64 with zero immediate joins. Two subsequent disjoint experiments tried prioritizing the last open move of a parent. Subtracting 4 from its ranking score or 2 for other predicted losses gave 0/64. Subtracting 3 only for last moves with a predicted mover win also gave 0/64. These were different samples, so they do not establish a general ranking comparison. We retained the original selector.
