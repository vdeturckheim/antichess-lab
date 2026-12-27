# Searching during graph refresh

Each CUDA worker used to wait for the CPU to rebuild the proof graph. The optional [wrapper](overlap.sh) originally took 64 active paths from the previous snapshot and now searches up to 192 of them concurrently with that rebuild. It uses the existing bands128 kernel with a three million node budget per position. The [selector](spare.cpp) uses low proof or disproof numbers, path length, side and remaining legal alternatives. It skips previously attempted extra paths and positions with a recorded search over 180,000 expansions. A small proof number is a scheduling hint only.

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
read -r run main_ms tail_ms imported width extra_ms <spare-runs/timing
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

## Adaptive batch size

The worker starts at 192 roots with at least 60,000,000 KiB available and falls back to 64 below that threshold. A tail over one second lowers the next limit by 64, down to 64. A tail of at most half a second raises it by 64, up to 192. The timing log now appends the requested width and elapsed milliseconds through staged replay. The original four-column logs remain readable.

Two runs on the same 192 positions compared one wide batch with three consecutive batches of 64. The position budget, bands128 policy, executable and GPU were identical. Both trials ran wide first on a shared GB10. Other searches were active, so these timings are illustrative. They include process startup.

| Trial | Wide seconds | Three small batches in seconds | Proofs each way | Changed outcomes | Changed proof-number estimates | Changed expansion counts |
|---|---:|---|---:|---:|---:|---:|
| 1 | 3.75 | 2.52 + 5.49 + 3.67 | 67 | 0 | 23 | 25 |
| 2 | 7.37 | 4.40 + 5.51 + 3.67 | 67 | 0 | 20 | 22 |

The JSON files matched byte for byte within each trial and all 67 certificates passed replay. The estimates and expansion counts varied, so these runs establish neither deterministic search nor a fixed speedup. A separate deep-search trial combined three 13-root material128 jobs at 15 million nodes per position. It took 12.95 seconds versus about 15 seconds between historic launch timestamps. All 39 outcomes matched and 18 proofs passed. We left deep-search scheduling unchanged.

From an idle worker with the same binaries, run the [comparison script](bench-width.sh) on a saved 192-row task file. The exact research frontier is transient. The script checks outcome equality, certificate equality and replay and reports any changes to the heuristic scores.

```bash
bash /path/to/bench/c4gpu/early/bench-width.sh spare-runs/round.EXAMPLE/tasks
```

### First adaptive refresh on each live worker

Each worker took 192 positions. The comparison uses the immediately preceding 64-position batch on the same worker. Refresh times include the tail after the graph rebuild. The extra job time covers selection, search and staging through replay, which overlaps the graph rebuild.

| Worker | Previous imports | Previous refresh ms | Wide imports | Wide refresh ms | Extra job ms | Wide tail ms | Wide expansions |
|---|---:|---:|---:|---:|---:|---:|---:|
| A | 22 | 11028 | 64 | 11730 | 3945 | 232 | 56172963 |
| B | 20 | 11358 | 34 | 12395 | 4043 | 327 | 53834311 |
| C | 18 | 10319 | 69 | 10726 | 3864 | 195 | 59005085 |
| D | 20 | 8737 | 67 | 8793 | 4156 | 213 | 50528574 |

All 234 imports passed independent staged replay. Across the four workers, imports rose from 80 to 234 while aggregate refresh time rose from 41.442 to 43.644 worker-seconds. This is 2.78 times as many checked imports per worker-second during refresh. The selected positions differed between rounds. These counts do not measure unique positions across workers, parent closures, opening coverage or total time to proof.

## Main scout search

The regular scout round uses a separate setting from overlapping retries. With 2,400 inputs, increasing the number of roots per CUDA launch from 190 to 570 cuts the number of launches from 13 to 5. Each position still receives a one million node budget. The deep-search chunk size stays unchanged.

Two full trials used the same saved 2,400-row 12.Kd1 frontier, material128, a GB10 with concurrent production load and two CPU threads. The timer covers the sequence of search processes and their verification and output writes. It excludes splitting, the subsequent independent replay, rebuilding the graph and the deep search.

| Trial | 190 roots per launch | 570 roots per launch | Certificates per configuration |
|---|---:|---:|---:|
| 1 | 15.079 s | 8.899 s | 1,296 |
| 2 | 14.765 s | 8.472 s | 1,296 |

Both full trials ran the smaller batches first. Within each trial the proof files matched byte for byte and each configuration passed independent replay. The remaining 1,104 positions were unresolved in each run. In a separate test on the first 570 rows, running wide, narrow, narrow, wide took 1.367, 2.477, 3.898 and 1.953 seconds respectively. All four runs replayed 304 certificates.

Across the two full trials, the scout step took 41.8% less elapsed time in aggregate. The sample is small and the positions are identical across trials. These timings cannot predict a date for a proof of 1.c4.

### Reproduction

From an idle worker directory containing search and lift.base, supply a saved 2,400-position task list to the [scout benchmark](bench-scout.sh). The exact transient frontier is not included.

```bash
bash /path/to/bench/c4gpu/early/bench-scout.sh waves/204/tasks
```

For the [adaptive driver](adaptive.sh), export SCOUT_CHUNK=570 before starting. This opt-in setting overrides CAP and CHUNK only when splitting a new one-million-node scout batch with at least 60,000,000 KiB available memory. A width of 570 permits up to 570 million node slots, so use it on a machine with sufficient CUDA-accessible memory. Existing checkpoint splits keep their original width. With the setting unset the original behavior is preserved.
