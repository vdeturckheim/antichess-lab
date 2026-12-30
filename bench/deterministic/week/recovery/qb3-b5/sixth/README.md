# Four targets after 5.Nc3 Nxa2

All four remain open in the [4...Kxd7 line](../king/). Each begins with 1.c4 Nc6 2.Qb3 b5 3.Qxb5 Nb4 4.Qxd7 Kxd7 5.Nc3 Nxa2. The 2.Qa4 order passes the same checks.

| Rank | Continuation | Decisions tested | Distinct trees checked | Decisions closed for Black |
|---:|---|---:|---:|---:|
| 0 | 6.Nxa2 e6 7.Nb4 | 12 | 991 | 2 |
| 1 | 6.Nxa2 e6 7.c5 | 26 | 716 | 5 |
| 2 | 6.Rxa2 Rb8 7.Rxa7 Rxb2 8.Rxc7 Kxc7 9.Bxb2 Qxd2 10.Kxd2 | 9 | 803 | 0 |
| 3 | 6.Rxa2 Ba6 7.Rxa6 Rb8 8.Rxa7 Rxb2 9.Rxc7 Qxc7 10.Bxb2 | 19 | 301 | 0 |

The two wins in rank 0 are against 9.Rxc7 and 9.Kxd2 after 7.Nb4 Bxb4 8.Rxa7 Bxd2. In rank 1, Black wins against 8.e3 and 8.f4 after 7.c5 Bxc5. Against 8.Kd1 Bxf2, Black wins against 9.Rb1, 9.b3 and 9.Kc2. Other replies still need work.

Rank 2 has a promising attempt with **10...Bh3**. Black wins after 11.Nxh3. Against 11.gxh3 Nf6 this screen covers 22 of 24 replies, leaving 12.Ba3 and 12.Nd5. Missing descendants on a selected line can multiply when explored further. The gap count in each manifest describes only that particular strategy.

## Reproduce

Use the [week binaries](../../../) and zstd on Linux. From the repository root run

```bash
d=bench/deterministic/week/recovery/qb3-b5/sixth
t=$(mktemp -d)
bash "$d/replay.sh" "$week_bin" "$t/check"
```

The check expands each requested position by two plies. It verifies the trees with both rule engines, assembles strategies for the selected parents and replays each completed one in both histories. The numbered directories contain the requests, manifest, deduplicated proof trees and raw timings. Counts in the table are per history, with a distinct tree identified by its full input key.

For discovery, compile the [CPU screen](../race/screen.cpp) as in the [timing study](../race/). Use the local CUDA worker, the rank and a new directory per request.

```bash
base=$(head -1 "$d/$rank/requests")
while read -r key; do
    MORE=${key#"$base"} bash "$d/survey.sh" "$week_bin" "$rank" "$owner" "$screen" "$t/$key"
done <"$d/$rank/requests"
```

The first rank 0 attempt returned no witness at the starting position and its wrapper refused the empty stream. We updated the wrapper to keep the unresolved history and repeated the run. No empty stream receives a game value.
