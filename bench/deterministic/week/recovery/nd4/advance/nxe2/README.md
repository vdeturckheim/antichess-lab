# Refuting six Black replies after 5...Nxe2

[Continue with 7...Nf6](followup/) for deeper certificates and an audit of the White replies after 7.Qxd8.

After **1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 Nd4 5.Qxd7 Nxe2**, six White choices remain open in this experiment. For each choice the archive eliminates one Black reply. The two earlier Black wins in the [parent study](../) are unaffected.

| White on move 6 | Black reply | First winning White move | Proof nodes |
| --- | --- | --- | ---: |
| Nxe2 | Bxd7 | g4 | 190 |
| Bxe2 | Bxd7 | Bg4 | 205 |
| Kxe2 | Bxd7 | g4 | 159 |
| Qxc7 | Nxc1 | Qxd8 | 299 |
| Qxd8 | Nxc1 | Qxc7 | 81 |
| Qxe8 | Nxc1 | Qxd8 | 10,602 |

Four of these six replies already had refutations in the search snapshot. The proofs after **6.Qxc7 Nxc1** and **6.Qxe8 Nxc1** filled two holes in that snapshot. No priority claim is intended.

The last row required a change of search target. **6.Qxe8 Nxc1 7.Qxd8 Nxa2 8.Rxa2** left 20 legal Black moves. A 12.8 million slot search found 19 White wins. After the remaining **8...Rb8**, searching White captures separately found **9.Qxc7**. Combining the 20 witnesses closed the line through 6...Nxc1. Capturing the king is legal here.

## Best candidate for a Black win

Try **6.Qxe8 Nxg1**. We have verified Black wins after **7.Rxg1**, **7.Qxf8** and **7.Qxe7**. The only remaining White capture is **7.Qxd8**. Among the 23 legal replies to that capture, 11 are verified White wins. The 12 remaining moves are open in this archive. In particular, **7...c5** and **7...e5** both fail to **8.Rxg1**. A win for Black after any one reply would settle 6.Qxe8 in this line.

## Reproduction

Run from the repository root on Linux with the native week tools and zstd.

```bash
week=bench/deterministic/week
d=$week/recovery/nd4/advance/nxe2
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin"
bash "$d/regenerate.sh" "$t/bin"
```

The first script independently replays all 31 full histories with both checkers. [signs.tsv](signs.tsv) records the key, side-to-move outcome and size of each tree. The 66,830 proof nodes count every tree separately. The second script reruns the 32 [searches](jobs), reconstructs the 20-way branch using an empty private database and requires byte equality with the decompressed archive.

[screen.jobs](screen.jobs) and [screen.csv](screen.csv) record 102 initial probes. [success.csv](success.csv) records the 32 probes used for regeneration. The sets overlap. Each job lists the full key, target color, slot budget, profile, scale and extraction depth, in the argument order of `jobs/split` before its output filename. Each CSV row lists key, expansions, slots used, extracted trees, deferred histories and elapsed seconds. The successful subset used 18,896,970 expansions and 2.86 summed search seconds. This excludes exploratory runs, composition and verification. A deferred history has no adjudicated result.
