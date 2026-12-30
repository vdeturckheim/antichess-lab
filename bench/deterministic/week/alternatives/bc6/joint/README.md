# White wins after 8...c6 in two move orders

After **1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2**, the [earlier experiment](../README.md) left the
same two difficult positions in two White plans. The replies
**7.e3 Rxd2 8.Kxd2 c6 9.c5** and **7.c5 Rxd2 8.Kxd2 c6 9.e3**
reach the same position. Both now have a complete White strategy.

| Closing line | States in added proof | Unfolded visits |
|---|---:|---:|
| 9...Qa5 10.Ba6 Qxc5 11.Bxb7 Bxb7 12.Na3 Qxe3 | 47,471 | 144,586 |
| 9...Qc7 10.Ba6 Qxh2 11.Rxh2 bxa6 12.Rxh7 Rxh7 | 921,283 | 789,922,293,105,716 |
| Each full strategy starting after 8...c6 | 1,020,155 | 789,922,293,330,340 |

The last row includes the existing proofs of the other replies. In
particular, after 10...Qxh2 White plays 11.Rxh2. The earlier archive's
Black win against 11.Bxb7 is excluded from the composition.

| Position | Verified White wins among Black replies | Still open in this experiment |
|---|---:|---|
| 7.e3 Rxd2 8.Kxd2 | 13/16 | b5, c5, Nh6 |
| 7.c5 Rxd2 8.Kxd2 | 11/15 | b5, b6, d5, d6 |

These results rule out 8...c6 as a successful Black defense in each
line. Neither 7.e3 nor 7.c5 is proved winning here.

## Independent replay

Run on Linux with the [week](../../../build.sh) dependencies and zstd.
No GPU, tablebase or search is needed for replay.

```bash
week=bench/deterministic/week
d=$week/alternatives/bc6/joint
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/audit"
```

The script replays the earlier certificates, checks both new cuts and
rebuilds the two parents. It requires no remaining gaps and runs both
White DAG checkers from the full opening histories. Each parent checks
560,555 White choices and has height 152. [Cuts](cuts.sign) and
[parents](parents.sign) list UCI history, sign for the side to move,
unfolded visits, states, choices and height. For further joins pass
`$t/audit/a.merged/manifest` followed by `$t/audit/a.merged` to the
White joiner for 7.e3. Use `b.merged` for 7.c5.

## Repeat the search

Use the [pilot](../../../recovery/strike/ten-g3/pilot/) and local
WDL and DTZ files. The [718-file list](tables.sha256) covers a fresh
byte-identical rebuild. It includes tables opened during discovery
and need not be minimal. The initial searches used up to 18.7 million slots
each, profile 14 and scale 6. They expanded 13,325,670 and 12,573,074
nodes respectively. The finisher converted table exits into ordinary
legal moves. Table estimates alone establish no outcome.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
( cd /path/to/tables && sha256sum -c "$OLDPWD/$d/tables.sha256" )
WDL=/path/to/tables WDL_PIECES=6 RAYON_NUM_THREADS=1 \
    bash "$d/rebuild.sh" "$t/pilot" "$t/rebuilt"
```

The rebuild compares both generated DAGs byte for byte. The two
`.search` logs show the pilot's provisional proof and disproof
numbers, expansions, slot count, reuse, table probes and table hits,
then provisional states, choices and elapsed microseconds. The
`.finish` files record completion counts. The `.time` files give
finisher wall seconds and peak KiB on GB10 under load, excluding the
search and independent checks.
