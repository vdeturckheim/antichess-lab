# White strategies after 7...Qxg2 8.Bxg2

Start with **1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 d6 5.Qxc6 d5 6.cxd5 Qxd5 7.Qxe8 Qxg2 8.Bxg2**. Under antichess rules Black now has 20 moves. The [certificates](trees.tsv.gz) prove a White win against **15**, with 206,244 tree nodes across the fifteen roots. [Five replies](open.keys) remain uncovered here. A missing certificate leaves the result unknown, so this snapshot gives no verdict on 8.Bxg2.

| Black plays | White plays | Covered replies |
|---|---|---:|
| 8...a5, ...Ba6, ...Be6, ...Bf5, ...Bg4 | 9.Qxf8 | 5 |
| 8...c5, ...c6, ...e5, ...e6 | 9.Qxc8 | 4 |
| 8...Bd7, ...g6, ...Nf6, ...h5 | 9.Bxa8 | 4 |
| 8...Rb8 | 9.Qxe7 | 1 |
| 8...Bh3 | 9.Qxa8 | 1 |
| 8...a6, ...Bb7, ...g5, ...Nh6, ...h6 | Unknown | 0 |

Changing one White choice deep in a strategy helped close two branches. After **8...a5 9.Qxf8** we checked all 21 Black replies. Against 9...h6 the successful choice was **10.Qxc8**. Against 9...g6 we used **10.Qxc8 Rxc8 11.Ba8**, giving a 127,401-node subtree. The full 8...a5 strategy has 148,046 nodes.

Against **8...Rb8 9.Qxe7 Rxb2 10.Qxf8**, two alternative queen captures helped avoid expensive pawn promotion lines. The 9,995-node strategy includes both continuations.

- 10...Rxd2 11.Qxc8 Rxe2 12.Qxc7 Rxf2 **13.Qxg7**
- 10...Rxb1 11.Qxc8 Rxc1 12.Qxc7 Rxe1 13.Qxg7 Rxa1 14.Qxh7 Rxa2 **15.Qxa7**

## Replay on Linux

Run from the repository root. No tablebases or remote data are required.

```sh
week=bench/deterministic/week
p=$week/recovery/pawn/bg2
tmp=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$tmp/w"
bash "$p/replay.sh" "$tmp/w" "$tmp/result"
```

The script enumerates Black's legal moves from the full history, independently replays every strategy with the array and bitboard checkers and compares the signs, sizes and missing keys to the checked-in lists. A positive sign means the player to move, White here, has a winning strategy. Each TSV row holds a history and its complete JSON certificate. A strategy from a transposition still needs replay with the destination history.

For three specific discoveries, rerun the native CPU search with the shared DFPN implementation.

```sh
bash "$week/alternatives/d5/build.sh" "$tmp/w/jobs" "$tmp/shared"
bash "$p/retry.sh" "$tmp/w" "$tmp/shared/split" "$tmp/retry"
```

[Trial rows](trials.tsv) contain history, slot cap, expansions, slots used, proof nodes and SHA-256 of the output row. These reruns target the positions after 10.Qxc8 against ...h6, 11.Ba8 against ...g6 and 13.Qxg7 against ...Rb8. The script uses White as the search objective, profile 13, scale 10 and a frontier height of 10. It checks both replays, the exact output hashes and the search counters. The rows are selected successful searches. They exclude failed attempts and provide no timing comparison.
