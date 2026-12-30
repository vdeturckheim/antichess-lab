# Six Black decisions with a single surviving White line

After 1.c4 b5 2.cxb5 d6 3.a4, consider the following route.

**3...Nc6 4.bxc6 Nh6 5.g4 Nxg4 6.Qc2 Nxf2 7.Qxh7 Rxh7
8.Kxf2 Rxh2 9.Rxh2**. The full move history is in [key](key).
Every White deviation from these six Black decisions has a checked
Black win. At 9.Rxh2, the same replay package establishes **12 White
wins in 19 legal Black replies**. The other seven are [open](open)
in this snapshot. One Black win there would suffice to eliminate
3.a4. Even refuting all 19 replies for White would only refute this
choice of Black moves. Earlier Black alternatives still matter.

| Black choice | White legal responses | Signed Black wins | Unresolved White reply |
|---|---:|---:|---|
| 3...Nc6 | 1 | 0 | 4.bxc6 |
| 4...Nh6 | 21 | 20 | 5.g4 |
| 5...Nxg4 | 21 | 20 | 6.Qc2 |
| 6...Nxf2 | 2 | 1 | 7.Qxh7 |
| 7...Rxh7 | 1 | 0 | 8.Kxf2 |
| 8...Rxh2 | 1 | 0 | 9.Rxh2 |

The [census](../census/) identifies 3...Nc6 as a response with a
single forced fourth move. Following only Black choices with one
unproved White response exposed the narrow route above. This selected
a late branching point where an overlooked Black move would propagate
to the opening. The 41 Black sibling certificates came from previous
searches. Their replay covers 356,601 expanded nodes.

## What failed for Black

A CPU search at 2.05M slots per Black choice settled 9...a5, ...Rb8,
...Be6, ...Bf5, ...d5, ...e5, ...Kd7, ...f5 and ...g6 for White in
340 expanded proof nodes combined. The next three used a table-guided
plan and an exact continuation down to terminal positions. No external
tables are required for verification.

| Black reply | Winning first move | Distinct states | White decisions | Max plies |
|---|---|---:|---:|---:|
| 9...Bb7 | 10.cxb7 | 2,302,877 | 1,437,792 | 178 |
| 9...Qd7 | 10.cxd7 | 5,556 | 2,585 | 32 |
| 9...f6 | 10.d3 | 102,912 | 57,526 | 104 |

In particular, **9...Bb7 10.cxb7 Qd7 11.bxa8=N** appears in the
checked strategy. The unfolded count for 9...Bb7 exceeds the range
of a 64-bit unsigned integer. The two verifiers check a shared
acyclic graph and agree on 18,833,133,479,598,485,252 expanded nodes.

## Reproduction

Run from the repository root on Linux. This builds the week tools
and a White specialization of the two graph verifiers.

```sh
week=bench/deterministic/week
d=$week/armsprint/nh6
t=$(mktemp -d)
bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white" "$t/checked"
```

The first stage regenerates all six decisions, verifies the exact
sibling set and checks both tree archives from the starting position.
The second reconstructs three graphs from compressed ranks and checks
every history with both the array and bitboard replayers. The last
step compares the residual list to `open`.

The original screen used
`"$t/bin/jobs/split" "$history" white 2050000 14 4 7 "$t/gaps"`
on each first column of [screen.csv](screen.csv). Later columns record
expansions, slots used, extracted subproofs, gaps and elapsed seconds.
To repeat the guided search, prepare the
[pilot](../../recovery/strike/ten-g3/pilot/) with local WDL and DTZ
tables. Set `WDL` to the table search path and `pilot_bin` to the
built pilot directory. Table coverage can affect the search.

```sh
p=$week/recovery/strike/ten-g3/pilot
export PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1
while read -r id cut slots steps profile scale; do
  k=$(cut -f1 "$d/$id.sign")
  bash "$p/run.sh" "$pilot_bin" "$k" "$t/$id" "$cut" "$slots" "$steps" "$profile" "$scale"
done <"$d/requests"
```

The file `measurements.tsv` preserves the pilot counters, completion
counters and wall time, user time and peak RSS (KiB) by stage.
`replay.time` uses the same three timing fields for packaged replay.
Each `.sign` contains full history, result for side to move,
unfolded nodes, unique states, decisions and maximum depth.
