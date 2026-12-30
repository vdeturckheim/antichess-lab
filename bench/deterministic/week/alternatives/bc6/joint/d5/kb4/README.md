# 18.Kb4 loses to 18...cxb4

The [earlier cut](../README.md) left four of 23 White moves open after
15.Be2 Bxe2 16.Nxe2 e6 17.dxe6 fxe6. The alternative 16...e5 allows
17.dxe6 en passant. Either order of the earlier rook and pawn captures
is possible. **Black wins after 18.Kb4 in all four histories.** This
brings coverage to 20/23 on each history. The unresolved moves here
are 18.Na3, 18.Na7 and 18.Nd6. They carry no result in this package.

## Replay

Use the same Linux binaries as in [the parent directory](../README.md).
From the repository root run

```sh
d=bench/deterministic/week/alternatives/bc6/joint/d5/kb4
bash "$d/replay.sh" "$WEEK_BIN" new-kb4
```

The script rechecks the old cut, matches its four open 18.Kb4 histories,
regenerates the forced 18...cxb4 and all 17 White replies, and checks
the 23 [DAG streams](moves.zst) and 15 [short trees](trees.zst).
The TSV rows give the full prefix and either space-separated UCI
decisions for Black or a tree. The joiner constructs one strategy
from the 38 roots. Both the mailbox and bitboard verifiers replay the
result after each full opening prefix. No table files are needed.
The output is `new-kb4/assembled/1.dag` with a four-row manifest and
three hard links to the same moves.

The [final checks](verified.tsv) agree on 453,064 distinct boards,
255,971 Black choices and a maximum depth of 106 plies. Expanding the
DAG as a tree would give 4,281,223,988,388 nodes. That number describes
the mathematical strategy and does not count hardware operations.

## Discovery

A five-piece pilot found a candidate with profile 13, scale 10 and
8,910,000 slots. A single attempt to complete the strategy from that
plan crossed the 512-ply traversal guard after 47,433,281 steps.
Splitting the root allowed different search parameters in the
expensive subtrees.

* Ten of the 17 responses used the corresponding paths of the first
  plan. Two small alternatives used independently generated short
  trees. For 19.Nbc3 bxc3 20.Nxc3 and 19.Nec3 bxc3 20.Nxc3 the same
  stream passes from either history. Each replay has 167,455 states.
* A three-piece pilot proved the replies after 19.Na3 and 19.Nd6.
  The last branch was 19.Na7 Rh3 20.gxh3 Bd6. Its 13 White replies
  include 21.Ng1 Ne7 with nine continuations and 21.f4 Bxf4 with two.
  Splitting at both of these decisions allowed the remaining pilots
  and short trees to finish. The [input checks](seeds.tsv) give
  individual strategy counts before joining.

The [successful pilot records](pilots.tsv) contain twelve independent
calls. Columns 1–6 are the prefix, leaf piece count, slot and step
budgets, profile and scale. Columns 7–13 give proof number, disproof
number, expansions, used slots, reused slots, table probes and hits.
Columns 14–15 are seconds and peak KiB for the pilot. Columns 16–20
are completion steps, planned states, emitted states, choices and
microseconds. The last two columns give seconds and peak KiB for
completion. These exclude unsuccessful trials, the shared GPU scout,
assembly and verification. They cannot be added to obtain a full
time to proof.

To repeat these proposals, follow the [pilot setup](../../../../../recovery/strike/ten-g3/pilot/)
and set `WDL` to the local table directories. Table availability
and the search version can change which proposals finish. The archived
proofs above are the reproducible input for the result.

```sh
pilot=bench/deterministic/week/recovery/strike/ten-g3/pilot
export PILOT_SIDE=black PILOT_SIGN=1 PILOT_RESET_DEPTH=14 WDL_PIECES=6
i=0
while read -r key pieces slots steps profile scale remaining;do
  i=$((i+1))
  export PILOT_PRUNE=6
  if [ "$pieces" = 4 ];then export PILOT_PRUNE=5;fi
  bash "$pilot/run.sh" "$PILOT_BIN" "$key" "replan-$i" \
    "$pieces" "$slots" "$steps" "$profile" "$scale" </dev/null
done <"$d/pilots.tsv"
```
