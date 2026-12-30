# Four Black wins below 6.Nc3

```text
1.c4 Nc6 2.Qa4 d5 3.Qxc6 bxc6 4.cxd5 Qxd5 5.g4 Bxg4 6.Nc3 Qxa2
```

Black has verified wins at **four of the ten [target histories](targets)**
from a frozen partial strategy. Each target continues the line above.
The ten keys do not encode the other branches of that strategy.
Six targets remain open in this sample. None of these results settles
6.Nc3, 5.g4 or 2.Qa4.

| Target line | Last White move | Certificate | Size |
|---|---|---|---:|
| 2 | 14.Ke3 | Tree | 24,514 nodes |
| 8 | 16.Rxc7 | Tree | 4,735 nodes |
| 9 | 16.Rxg7 | Tree | 836 nodes |
| 10 | 16.Ne2 | DAG | 219,689 states |

## Search

A first pass tested each of the four Black captures after 6.Nc3.
The second pass used the frozen positions directly, with separate
[DFPN](split.tsv) and [tablebase-assisted](pilot.tsv) runs. The third
pass took four outstanding descendant positions and searched each
with a fresh budget. All times are per process on a shared GB10 CPU.
The proof search numbers in the logs are heuristic until the resulting
strategies pass independent checks.

Rows 2 and 8 closed directly in DFPN with 13.7 million slots,
profile 16, scale 4 and extraction depth 4. Row 9 needed an additional
subproof after 16...Rxc1 17.Rxg8 Rxd1 18.Rxe8, using 26.8 million
slots, profile 14 and scale 6. The tree composer then rebuilt row 9
with that subproof. Row 10 used a pilot with four-piece exits,
six-piece pruning, 11.5 million slots, profile 14 and scale 0.
The completion pass with 15 million slots replaced the exits with
explicit continuations in 3.22 seconds, peaking at 119,168 KiB.
The result has 122,593 moves and a longest path of 130 plies.
It took 0.23 and 0.44 seconds to check with the two implementations.

## Replay

On Linux from the repository root, with Bash, zstd and the week
build dependencies installed, run

```bash
week=bench/deterministic/week
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/qa4-nc3/replay.sh" "$t/bin" "$t/results"
```

Replay needs no tablebase or worker database. Both independent
implementations must agree on the signs and counts for each full
history. The output includes `trees.tsv`, `1.dag`, `manifest`
and the six keys in `remaining`.
