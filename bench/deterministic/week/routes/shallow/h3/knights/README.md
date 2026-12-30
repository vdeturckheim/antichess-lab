# Two more knight moves lose after 9.Rxa8

**White wins against 9...Ng4 and 9...Nf5** in both capture orders from
the [6.h3 study](../). Together with the previous nine wins this excludes
11/13 Black choices. The two other legal moves are 9...Kd7 and 9...Ng8.
This result alone gives no verdict on either move or on 6.h3.

| Black move | States | White decisions | Maximum further plies |
|---|---:|---:|---:|
| 9...Ng4 | 4,408,772 | 2,748,505 | 194 |
| 9...Nf5 | 7,606,859 | 4,804,040 | 202 |

The two move orders use the same decision streams. Each verifier rebuilds
the actual history and checks each strategy independently. No tablebase
access is required. From the repository root, on Linux with C++23 and zstd,
use the following commands. The last line checks the original nine wins.

```bash
week=bench/deterministic/week
p=$week/routes/shallow/h3
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/shortcut/build.sh" "$t/tools/jobs"
bash "$week/recovery/pawn/nh4/build.sh" "$t/tools" "$t/tools/white"
g++ -std=c++23 -O3 bench/frontier/expand.cpp -o "$t/tools/jobs/expand"
bash "$p/knights/replay.sh" "$t/tools/jobs" "$t/tools/white" "$t/knights"
bash "$p/replay.sh" "$t/tools/jobs" "$t/tools/white" "$t/base"
```

## Search

Both GB10 CPU runs used White pilot sign +1, four-piece cutoff, pruning
through six pieces, profile 13 and scale 4. The slot caps were 54M for
Ng4 and 103M for Nf5. The [pilot records](pilot.tsv) contain the move,
pilot command arguments after the key (with side and sign before the
cutoff), PN, DN, expansions, slots used, reused entries, probes and hits.
The [stage records](stages.tsv) give move, phase, elapsed and user
seconds, peak KiB and exit status.

The archived seeds are scheduling hints. A first finish-small pass at
reset depth 50 used budgets of 37M and 123M calls respectively. It left
four and 84 deferred decisions. Both searches resumed those moves at
depth 91 with a 43M-call budget. The phase named fifth is that resumed
pass. The original search used local WDL and DTZ data. Neither a seed nor
the deferred states were counted as proof.
