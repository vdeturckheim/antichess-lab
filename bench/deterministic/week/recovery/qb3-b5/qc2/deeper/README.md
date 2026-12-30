# Capture order after 14...g5

The [eight histories](../README.md) reach the same position after 12...hxg6. Each was replayed separately. The strategies below narrow individual decisions. The three parent gaps remain open.

After either **13.Kc2 or 13.Kc3**, continue 13...Rxh2 14.Rxh2 g5 15.Bxg5 Bh6. White has three legal captures.

- **16.Rxh6** loses to 16...e6 17.Rxe6. Both 18-node Black proofs are in [the checked results](sign). The capture 17.Rxe6 is compulsory.
- **16.Bxe7** forces 16...Kxe7 17.Rxh6. White wins against nine of the eighteen legal Black replies under each king route.
- **16.Bxh6** leaves twelve legal Black moves. The [compact trees](trees.zst) prove White wins against four with Kc2 and seven with Kc3. On the Kc3 line a [separate DAG](e6.zst) refutes 16...e6 with 17.Kc4. The DAG verifiers report [7,574 states and 19,609,017 replay nodes](e6.sign). Its negative sign records a loss for Black to move. A second [DAG](kf8.zst) refutes 16...Kf8 via 17.Bxf8, with [2,739 states and 453,519 replay nodes](kf8.sign). This brings the Kc3 line to nine of twelve replies, leaving 16...Kf7, 16...Kd8 and 16...Rc8 unclassified.

Switch the order to 14...Bh6 15.Bxh6. Both 15...Kf8 defenses now fail. After 16.Bxf8 Rxf8, the checked White answers are 17.Rh5 for Kc2 and 17.Rd1 for Kc3. For 15...g5 16.Bxg5, the trees show seven additional White wins across the two histories. The four king moves Kd7, Kd8, Kf7 and Kf8 transpose through 17.Bxe7 Kxe7. Those positions remain open.

## Reproduction

Use Linux, Bash, GNU utilities, zstd, gzip, C++23 and the week build dependencies. Replaying the shipped proofs needs no endgame tables. Both array and bitboard implementations must agree. The script runs the prior audit, reconstructs each full prefix, and checks all transferred results.

```sh
week=bench/deterministic/week
d=$week/recovery/qb3-b5/qc2/deeper
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/bin/white"
bash "$d/replay.sh" "$t/bin" "$t/bin" "$t/replay"
bash "$d/rebuild.sh" "$t/bin" "$t/rebuilt"
```

The rebuild runs the [selected DFPN jobs](jobs) on one CPU thread and composes their parents. Both DAGs used the [WDL pilot](../../../strike/ten-g3/pilot/README.md). The [request](e6.request), [pilot log](e6.pilot) and [completion record](e6.finish) describe 16...e6. The [second request](kf8.request) used a three-piece exit. A four-piece trial for this position exhausted five million completion steps. Profile and scale also changed, so this comparison does not isolate the effect of the exit threshold. To attempt rediscovery with a separately built pilot and local antichess WDL tables, use

```sh
PILOT_SIDE=white PILOT_SIGN=-1 PILOT_PRUNE=6 \
  bash "$week/recovery/strike/ten-g3/pilot/run.sh" "$PILOT_BIN" \
  "$(cut -f1 "$d/e6.request")" "$t/discover" 4 17100000 5000000 14 6
PILOT_SIDE=white PILOT_SIGN=-1 PILOT_PRUNE=6 \
  bash "$week/recovery/strike/ten-g3/pilot/run.sh" "$PILOT_BIN" \
  "$(cut -f1 "$d/kf8.request")" "$t/discover2" 3 14800000 3100000 16 4
```

Set WDL to the local table directories as in the pilot instructions. Available tables may change discovery. A separate White safety trial on 13.Nf3 Rxh2 14.Nxh2 Rd8 15.Kd1 exhausted the 7.8 million state proposal budget. It yields no verdict.
