# Wider CUDA launches on the 1.c4 frontier

Each independent root owns one block. With a 120-million-slot allowance, a 15-million-slot root budget limited a launch to eight blocks. The pilot increases the maximum aggregate allocation to 480 million slots while preserving the per-root allowance. More blocks can run concurrently. Fewer process starts also reduce repeated context creation and index uploads. These tests measure their combined effect.

## Results on four busy GB10s

Each phase has two repetitions per configuration on each machine. Times sum worker seconds including the independent lift, excluding input splitting and scheduling. They are not elapsed cluster time. Each A/C worker ran narrow, wide, wide, narrow. B/D reversed the order. The ordinary searches continued and the first workers changed their live batch settings during testing. The comparison does not isolate load, thermal effects or differences between waves.

| Inputs | Phase | Width change | Narrow seconds | Wide seconds | Ratio |
|---|---|---|---:|---:|---:|
| Earlier waves | Scout | 120 → 480 | 33.44 | 14.73 | 2.27× |
| Earlier waves | Deep | 30 → 120 | 104.99 | 43.52 | 2.41× |
| Archive misses | Scout | 120 → 480 | 35.79 | 16.57 | 2.16× |
| Archive misses | Deep | 30 → 120 | 91.86 | 37.23 | 2.47× |

**2.37× on archive misses**, from 127.64 to 53.80 summed seconds. The earlier-wave ratio was 2.38×. Both arms returned identical status vectors in each test. Search expansion counts can vary slightly with thread scheduling. On the second set they summed to 461,426,304 and 461,426,170 across both repetitions. The speedup measured here does not predict time to a complete opening proof.

The first input set uses 480 scout paths from wave 20 and 120 deep paths from wave 21 per worker. The frozen archive had already absorbed many earlier results. For the second set each worker selected the first 600 distinct full FENs missed by the host archive from up to 2,400 as-yet unregistered children. The CUDA endgame index remained enabled in both configurations. Scout used material128 with one million slots and deep used bands128 with four million. The second set contains 994 replayed strategies across 2,400 tasks, counting each path once. Each proof applies to its indicated FEN and clock. Composition into the opening requires a further history check. The other 1,406 tasks remain unknown in this test.

- [First inputs](fusion.tsv.gz) and [timings](fusion.csv)
- [Archive misses](unseen.tsv.gz), [timings](unseen.csv) and [one set of certificates](unseen-proofs.tsv.gz)

## Reproduction

For the independent CPU audit, from the repository root run

```bash
bash bench/cluster/critical/check-fusion.sh
```

The TSV input columns are worker, phase, task key and FEN. The proof file uses JSON in the final column. Raw times are microseconds. To reproduce the timing protocol, prepare an isolated directory per worker and dataset as described in [the worker setup](README.md). Include lift.base, the prefilter as search, the same frozen archive and a matching LEAF_INDEX and LEAF_SHARDS. Exact cache snapshots are private. Use a fresh directory for each run.

```bash
# p is the absolute bench/cluster/critical directory
id=A
for phase in scout deep;do
  gzip -dc "$p/unseen.tsv.gz" |
    awk -F'\t' -v w="$id" -v m="$phase" '$1==w&&$2==m{print $3"\t"$4}' >"$phase"
done
bash "$p/fusion.sh" "$id"
```

For live follow-up the four focus workers use CAP=120000000, CHUNK=120, SCOUT_CHUNK=480 and FOCUS_SCALE=4 with the existing adaptive splitter. The width increases only with enough available memory. Existing split files are retained on resume. A live scout wave of 720 positions uses 480 plus 240. The higher per-root budgets in live deep waves have smaller widths. Their throughput needs separate measurement.

## Initial live check

The four complete waves immediately before each changeover and the first four fully widened waves after it cover a rotation through all four policies. The transitional wave is excluded. Times run from the first scout job to the next wave's first scout job. Counts are changes in the live verifier's registered results, including imported proofs and possible overlap.

| Worker | Earlier waves | Seconds | Results | Wider waves | Seconds | Results |
|---|---|---:|---:|---|---:|---:|
| A | 41–44 | 231 | 733 | 46–49 | 65 | 719 |
| B | 31–34 | 215 | 931 | 36–39 | 71 | 928 |
| C | 45–48 | 161 | 1,611 | 50–53 | 48 | 1,607 |
| D | 49–52 | 110 | 1,638 | 54–57 | 72 | 1,626 |

The earlier waves added 4,913 registered results in 717 summed worker seconds. The wider waves added 4,880 in 256. This short observation involves different positions and overlapping benchmarks. It does not establish a sustained cluster record. Neither bishop defense closed during the comparison.
