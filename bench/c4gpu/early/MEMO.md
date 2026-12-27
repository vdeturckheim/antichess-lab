# Reducing the CPU pause between CUDA batches

The adaptive search refreshes the graph after scouting and again after deeper searches. Most direct certificates survive both transitions unchanged. On one GB10 worker the median warm refresh took 7.27 seconds versus 13.44 seconds with the previous production binary. This measures one stage. It does not establish a speedup for solving 1.c4.

## What changed

- Skip child FEN construction for solved positions while preserving the legal move count in status.tsv. This also applies to the default build.
- With LIFT_MEMO, index prior direct replay results by path. Check a SHA-256 digest over the build timestamp, full FEN including clocks, result sign, node count and certificate JSON. Recheck misses and replace the local cache after a successful pass. The cache still reads every certificate.
- Always replay newly joined trees. A cached leaf cannot establish a strategy under a different approach history. Independently check the final strategy from its intended root with the full approach history before reporting a proof.

Only use a private, single-writer output directory. The memo is native binary data, neither portable nor authenticated. Discard it on checker changes, especially for reproducible builds with fixed timestamps. Never import or publish it. The standalone verifier has no memo support.

## Measurements

One frozen 12.Kd1 search snapshot contained 462,165 positions, 220,613 direct results, 377 joins and 234,067 active positions. GNU time reported elapsed seconds and peak RSS in KiB. GCC 13.3 on Linux AArch64, concurrent production load, three runs per steady-state condition.

| Executable | Seconds | Peak RSS (KiB) |
|---|---|---|
| Previous production | 13.66 / 12.77 / 13.44 | 1990080 / 1993216 / 1993216 |
| New code without memo, O3 native | 12.55 / 12.63 / 11.43 | 1148544 / 1147200 / 1148544 |
| Memo cold, O3 native | 14.04 | 1151744 |
| Memo warm, O3 native | 7.70 / 7.27 / 6.97 | 1195520 / 1192960 / 1191232 |

Warm runs reused all 220,613 results. Cold and warm outputs matched production byte for byte excluding the cache. For the separate no-memo control, status.tsv contained the different output directory name and matched after normalizing that prefix. A live refresh on another worker reused 346,472 results and replayed 1,565. A cold start costs extra time. The old executable and new builds also differ in compiler settings, so use the no-memo row to isolate the warm cache effect.

## Repeat on your own frontier

The large transient snapshot is not distributed. From the repository root, use a frozen copy of a run with seed, all.tsv and trees/certificates.tsv. Keep any pending JSON files with the journal. The benchmark copies these inputs before running. Use a GB10 with libcrypto.so.3 and GNU time.

```bash
p=bench/c4gpu/early
bash "$p/test-memo.sh"
tmp=$(mktemp -d)
git show d0a07fb:$p/lift.cpp >"$tmp/lift.cpp"
g++ -std=c++20 -O2 -I. -I"$p" "$tmp/lift.cpp" -o "$tmp/old"
bash "$p/bench-memo.sh" "$tmp/old" /path/to/frozen-run
```

The smoke test checks a forced capture, a joined proof, a truncated cache, a changed halfmove clock and rejection of a false terminal outcome. For a live worker, compile the optional executable in the repository root.

```bash
g++ -std=c++20 -O3 -mcpu=native -I. -DLIFT_MEMO bench/c4gpu/early/lift.cpp -l:libcrypto.so.3 -o lift
```

## First live transitions

For each worker, subtract the start timestamp of the last scout job from the start timestamp of the first focus job in the same wave. This includes the last scout, refresh and ranking. Times are whole seconds. The comparison is observational because workloads and search policies change between waves.

| Worker | Six preceding transitions (s) | First warm wave | Transition (s) | Hits | Replays |
|---|---|---:|---:|---:|---:|
| A | 22 / 23 / 23 / 24 / 23 / 24 | 201 | 11 | 284503 | 1394 |
| B | 23 / 24 / 25 / 22 / 22 / 22 | 240 | 14 | 289018 | 1136 |
| C | 27 / 27 / 25 / 26 / 27 / 26 | 224 | 11 | 346472 | 1565 |
| D | 15 / 14 / 15 / 15 / 16 / 16 | 197 | 10 | 223321 | 1294 |

The four transitions together took 46 worker-seconds versus 88 in the immediately preceding waves. These counts include reused local results and cannot be added to measure unique positions or root coverage.
