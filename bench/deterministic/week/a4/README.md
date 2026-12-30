# Eight gaps in a Black strategy after 3.a4 Bh3

After **1.c4 b5 2.cxb5 d6 3.a4 Bh3**, 4.gxh3 allows a verified Black win. A candidate Black strategy against 4.Nxh3 still needs eight proofs. The 335 verified trees in `closed.tsv.gz` contain 1,303,705 nodes. They cover every White alternative outside these eight paths. No result is assigned to 3...Bh3, 3.a4 or 1.c4.

The unresolved paths all pass through this line.

```
4.Nxh3 Nc6 5.bxc6 g5 6.Nxg5 Qb8 7.Nxf7 Qxb2
8.Bxb2 Kxf7 9.Bxh8 e5 10.Bxe5 dxe5
```

White has 19 legal moves here. Fifteen have verified Black wins. The other four account for eight gaps on five distinct boards. Each line in [open.txt](open.txt) includes the entire game history and ends with Black to move.

| Line | White move | Last move | Shared board |
| --- | --- | --- | --- |
| 1 | 11.f4 | 12.Nc3 | |
| 2 | 11.f3 | 14.Nc2 | |
| 3 | 11.f3 | 17.Kf2 | A |
| 4 | 11.Ra3 | 17.Kf2 | A |
| 5 | 11.Ra3 | 14.Nc4 | |
| 6 | 11.Ra3 | 17.Kf2 | A |
| 7 | 11.Na3 | 15.f4 | B |
| 8 | 11.Na3 | 15.f4 | B |

**Board A** is the first target for reuse. The three histories have different draw contexts. A Black win that replays in all three would leave one gap in each of the 11.f3 and 11.Ra3 branches. **Board B** arises through 13.f3 exf3 and 13.f4 exf3 en passant. A Black win replayed in both histories would finish 11.Na3. All these implications are conditional. An unsuccessful search does not establish a draw.

## Verify or extend

Run from the repository root with Bash, gzip, awk and a C++23 compiler.

```sh
d=bench/deterministic/week/a4
bash "$d/verify.sh"
```

The audit reconstructs the strategy from the open paths, requires one consistent choice on every Black turn, enumerates all other White moves, and checks the exact set of proof keys. Both [square](../../check.cpp) and [bitboard](../shortcut/bits.cpp) replays must agree on each tree's outcome and size. The script prints the open positions in FEN.

To complete the strategy, supply one full-history Black win per open key in the same tab-separated format. The optional command replays all evidence and only prints a root certificate after a complete join passes both verifiers.

```sh
bash "$d/verify.sh" all-eight.tsv > bh3.tsv
```

## Regenerate

```sh
bash "$d/rerun.sh" build-a4
```

Use a fresh output directory, 3 GiB of RAM and 2 GiB of disk. The sequential script replays the 126 searches in [plan](plan) using the [native DFPN splitter](../shortcut/). Each row gives job name, key, target, slot limit, profile, scale and extraction depth. The script rekeys two transpositions, assembles siblings and checks byte equality against the published proof set.

The [selected searches](attempts.csv) expanded 721,764,468 nodes. Their per-job elapsed times sum to 140.61 seconds on one ARM64 worker. They exclude other exploratory searches, composition and verification. This is neither a time to solve the opening nor a CPU/GPU comparison.
