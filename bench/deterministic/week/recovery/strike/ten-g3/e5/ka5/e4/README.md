# White wins with 20.e4 after 19...Ng6

The [combined certificate](win.zst) covers every legal Black move against **20.e4** in this [2.Qc2 position](../). Both independent verifiers accepted [12,076,925 states with 7,454,470 White decisions](verify.tsv). The longest continuation takes 236 plies.

| Reply to 20.e4 | Why it loses |
|---|---|
| 21 earlier moves | [White counterplay trees](../counters.tsv) |
| 20...Rd2 | [21.Bxd2 wins against all 18 replies](../bishop/) |
| 20...h5 | 21.gxh6 en passant gxh6 22.Bxh6 |
| 20...h6 | 21.gxh6 gxh6 22.Bxh6 |

The h-pawn lines transpose after White's first capture. The [first 21 replies](../h-first/) to 22.Bxh6 and the last one, [22...Rd2 23.Bxd2](../h-first-rd2/), form one strategy. Both checkers accepted it from [six complete opening histories](pawns.tsv). This tests the h-pawn lines in three move orders. The larger proof after 19...Ng6 applies only to the move order in [its own record](verify.tsv).

## Replay and rebuild

The [19.g5 tally](../g5-replies/) checks this archive and the other Black moves. To rebuild it separately, run from the repository root on Linux with Bash, GNU time and Zstandard.

```sh
week=bench/deterministic/week
k=$week/recovery/strike/ten-g3/e5/ka5
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$k/bishop/at-e4.sh" "$t/bin" "$t/white" "$t/baseline"
zstd -qdc "$k/h-first-rd2/strategy.zst" >"$t/rd2.dag"
REPLAY_JOBS=3 bash "$k/h-first/replay.sh" "$t/bin" "$t/white" "$t/rd2.dag" "$t/pawns"
cmp "$k/e4/pawns.tsv" "$t/pawns/sign.tsv"
bash "$k/e4/join.sh" "$t/white" "$k/h-first-rd2/strategy.zst" "$t/all"
cmp "$k/e4/verify.tsv" "$t/all/verify.tsv"
zstd -qdc "$k/e4/win.zst" |cmp - "$t/all/candidate/1.dag"
```

The [merge](join.time) took 49.53 seconds on a Linux GB10 worker. The [array checker](verify.time) took 13.31 seconds and the [bitboard checker](verifybits.time) 63.59 seconds. These exclude discovery and earlier per-branch checks. All time files give elapsed seconds followed by peak resident KiB.
