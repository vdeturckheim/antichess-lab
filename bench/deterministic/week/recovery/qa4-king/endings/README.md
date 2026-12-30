# Finishing five branches after 15...f4

Black has verified wins against **16.Kc2, 16.Ke2, 16.Be4** and, on the fourth path, **16.Bf3 g5 17.Bd5** and **17.Be4**. Each was constructed from a proof two or four plies deeper. The [five outstanding positions](../f4.open) in the earlier experiment are numbered in file order.

| Row | End of search prefix | Verified states | Seconds to verified proof | Earlier verified root | Earlier states |
|---|---|---:|---:|---|---:|
| 1 | 18.Kb2 | 2,216,507 | 58.65 | 16.Kc2 | 2,217,734 |
| 2 | 18.Ke3 | 3,451,298 | 78.18 | 16.Ke2 | 3,453,084 |
| 3 | 18.Kc2 | 3,498,034 | 84.01 | 16.Be4 | 3,500,597 |
| 4 | 18.Bxg8 | 5,652,348 | split across four workers | 17.Bd5 | 5,652,320 |
| 5 | 18.Bxh7 | 3,604,023 | 97.90 | 17.Be4 | 3,604,336 |

Row 4 needed a [separate split and merge](split/). All five strategies together with the earlier trees now [prove a Black win from 6.Kd1](../). The other sixth moves in [the 5...Bxg4 plan](../../qa4-c6/) are separate obligations.

## Measurement

Each numeric time includes one successful native CPU pilot, recursive completion and independent full-prefix replays by the mailbox and bitboard checkers. Runs shared machines with continuing CPU and CUDA search. They exclude previous attempts, installing tables, fetching data, constructing the earlier roots and reruns on a second worker. No CPU versus GPU comparison follows.

The [five-piece pilot](../../qa4-c6/six/) found proposals but struggled to finish them. Rows 1, 2 and 5 succeeded with four-piece exits, six-piece pruning, 39.5 million slots, profile 14 and scale 4. For row 3 the first retry exhausted its budget. A 117 million slot search with profile 13 and scale 6 produced a verifiable plan. For these four direct probes each directory holds the request, native logs, stage times, proposed plan and final choices. Time files give elapsed seconds and peak KiB. In each `sign` or `parent.tsv` the columns are history, sign for the side to move, unfolded nodes, distinct states, Black choices and maximum further plies.

## Check without tables or a GPU

Run from the repository root on Linux using the [week build](../../../../). Each command verifies the earlier partial strategy, checks the stored DAG from its full original history, constructs the earlier root with the finite sibling trees and checks the resulting DAG twice. Each row also passed this replay on a second machine. The verifier can use several GiB of RAM.

```bash
week=bench/deterministic/week
d=$week/recovery/qa4-king/endings
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
for n in 1 2 3 4 5;do
  bash "$d/replay.sh" "$t/bin" "$t/row-$n" "$n"
done
```

For optional regeneration of a direct probe (rows 1, 2, 3 and 5), set `WDL` and use [the pilot binaries](../../strike/ten-g3/pilot/). The table inventory influences the search. Replay is authoritative even if an alternative stream is produced.

```bash
n=1
read -r k pieces slots steps profile scale <"$d/$n/request.tsv"
PILOT_SIDE=black PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6 \
  bash "$week/recovery/strike/ten-g3/pilot/run.sh" "$pilot_bin" "$k" \
  "$t/rebuild-$n" "$pieces" "$slots" "$steps" "$profile" "$scale"
```
