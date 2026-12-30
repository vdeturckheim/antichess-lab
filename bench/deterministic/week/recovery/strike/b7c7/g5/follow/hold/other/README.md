# White can hold against three replies to 12.Kxh4

**White can avoid defeat against 12...Nd6, 12...Nf6 and 12...g5 in both capture orders.** This rules out a forced Black win through each of those replies. The certificates give no verdict on whether White can force a win. Other Black moves after 12.Kxh4 and the [2.Qb3 investigation](../../) remain open.

```text
1.c4 Nc6 2.Qb3 Nb4 3.Qxb4 d5 4.cxd5 Qxd5 5.Qxb7 Qxg2
6.Qxa8 Qxh2 7.Qxc8 Qxf2 8.Kxf2 Nf6
9.Qxe8 Nxe8 10.Rxh7 Rxh7 11.Kg3 Rh4 12.Kxh4
```

The other order is **9.Rxh7 Rxh7 10.Qxe8 Nxe8**. Both verifiers reconstructed each opening history from move one. Every White choice must be legal and every legal Black reply is included. All reachable terminals favor White. Cycles can preserve safety since repetition and move-clock draws prevent defeat. We use the existing [symmetry reduction for four or fewer pieces](../../../../../nxh3/kd8/).

| Black move | States | White choices | Legal Black replies | White terminals |
|---|---:|---:|---:|---:|
| [12...Nd6](e8d6.stats) | 17,617,334 | 11,775,424 | 68,838,528 | 422,569 |
| [12...Nf6](e8f6.stats) | 18,235,583 | 12,283,480 | 69,397,429 | 446,123 |
| [12...g5](g7g5.stats) | 58,362,220 | 38,951,726 | 202,813,169 | 1,117,167 |

The g5 result moves the start of the [earlier defense against 14...Ng7](../) four plies closer to the opening. White can avoid defeat after 12...g5 regardless of Black’s later choices.

The counts are per history. Summing the two capture orders would count the same continuations twice.

## Independent replay

Run from the repository root on Linux with Bash, C++23, GNU time and Zstandard. The two verifiers run concurrently without a GPU or tablebase.

```bash
week=bench/deterministic/week
p=$week/recovery/strike/b7c7/g5/follow/hold/other
t=$(mktemp -d)
nice -n 14 bash "$p/replay.sh" "$t/replay"
cat "$t/replay/VERIFIED"
```

The [script](replay.sh) compiles the independent mailbox and bitboard verifiers. For each history it rejects an empty stream, checks the entire policy and requires both counts to match the archived statistics. An optional second argument selects one move, for example `e8d6`. A verifier failure stops the script before it writes the final `VERIFIED` file. [Replay timings](replay.tsv) give seconds and peak process RSS in KiB. These checks ran on shared GB10 worker D.

## Restarting the search

Each knight search stopped at a limit of **12 million states**. It produced a sequence of legal move indices, with no verdict. On restart the generator read the same seed histories, rebuilt the graph by replaying those indices and continued with a limit of **42 million states**. We compared every saved byte with the beginning of the final stream. The g5 search raised its limit from **37 million to 72 million states** and regenerated its seed in 24.77 seconds. Neither the seed histories nor the incomplete proposals supply evidence of safety by themselves.

| Move | Saved bytes | Initial proposal, s | Resumed proposal, s | Resume through both checks, s |
|---|---:|---:|---:|---:|
| 12...Nd6 | 7,991,582 | 152.29 | 99.45 | 143.59 |
| 12...Nf6 | 7,896,958 | 152.80 | 125.99 | 174.08 |
| 12...g5 | 23,152,819 | 464.01 | 459.52 | 625.68 |

[Raw restart records](restart.tsv) separate the original seed, initial proposal, resumed seed step, resumed proposal and verification. For the initial g5 seed the external time and memory sample is unavailable. The [internal timer](g7g5.initial-seed.log) recorded 23,579,523 microseconds from search allocation through seed extraction.

The final column measures elapsed time from restart through verification. Each stage's memory figure is peak RSS in KiB. Worker D ran the knight searches and worker A ran g5. All timings include effects of concurrent workloads. They exclude earlier exploratory searches and do not compare against generating a full policy in one pass. The request rows list move history, policy owner, sign, table threshold, slots, state cap, centrality weight, profile and scale. The seed generation settings were ignored for the two knight restarts because the driver reused the original seeds.

### Optional proposal regeneration

The frozen seeds and the first bytes of each completed policy preserve the inputs to the restart without duplicating the checkpoints. With the local antichess tables in `WDL` and the [pilot build dependencies](../../../../../ten-g3/pilot/), the command below tries to reproduce the remaining bytes. Table availability and labels can affect search choices. Only the independent replay above is needed to check the result.

```bash
q=$week/recovery/strike/ten-g3/pilot
bash "$q/build-policy.sh" "$t/tools"
for m in e8d6 e8f6 g7g5; do
    read -r k side sign pieces slots cap weight profile scale <"$p/$m.request.tsv"
    n=$(awk -v m="$m" '$1==m{print $6}' "$p/restart.tsv")
    zstd -qdc "$p/$m.seed.zst" >"$t/$m.seed"
    zstd -qdc "$p/$m.policy.zst" >"$t/$m.full"
    head -c "$n" "$t/$m.full" >"$t/$m.prefix"
    "$t/tools/propose" "$k" "$t/$m.seed" "$cap" "$weight" "$t/$m.prefix" >"$t/$m.proposed"
    cmp "$t/$m.full" "$t/$m.proposed"
done
```
