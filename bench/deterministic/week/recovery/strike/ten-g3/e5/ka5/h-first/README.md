# Playing the h-pawn before the rook

In the [17.g4 line](../), after 19.g5 Ng6 20.e4, move the h-pawn first.
**20...h6 and 20...h5 lead to the same position.** This archive verifies
White wins against 21 of the 22 Black replies to 22.Bxh6, with 22...Rd2
left for a separate certificate. It includes no verdict on 20.e4.

| First move | Compulsory sequence |
|---|---|
| 20...h6 | 21.gxh6 gxh6 22.Bxh6 |
| 20...h5 | 21.gxh6 en passant gxh6 22.Bxh6 |

The first capture gives identical FENs, clocks included. The remaining
22...Rd2 is different from [playing the rook first](../next/). The
bishop on h6 can now take on d2. In the earlier move order it landed
on h6 after capturing the rook. Matching square occupancy matters when
reusing a strategy.

## Checking the proof fragments

In Bash on Linux, from the repository root, run

```bash
week=bench/deterministic/week
d=$week/recovery/strike/ten-g3/e5/ka5/h-first
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white"
```

The script checks the compulsory moves and enumerates all 22 replies
from each of six histories. It uses both mailbox and bitboard verifiers.
The histories include three ways to reach 20.e4 from the initial
position. Each of 18 short White proofs and three [larger strategies](dags.tsv)
is tested on all six. The six final lines list the missing 22...Rd2 keys.
No tablebase is used in replay.

With a separate raw White DAG starting immediately after 22...Rd2, run

```bash
bash "$d/replay.sh" "$t/bin" "$t/white" "$RD2_DAG" "$t/complete"
```

This tests the additional stream, joins it with the saved strategies
and independently verifies the combination from all six 20...h-pawn
histories before writing the shared DAG, manifest and signs. Link the
single DAG as 2.dag through 6.dag to replay the whole manifest directly.

## What made completion cheaper

On a shared GB10 CPU, [a first pass](baseline.tsv) ran the shared split
search separately on each of the 22 replies, using 3.2 million slots,
profile 13, scale 6 and depth 1. It returned 18 verified JSON trees. For
the other replies we separated the [DFPN search](scouts.tsv) for a
candidate strategy from the [completion](finish.tsv) of every provisional
tablebase exit.

| Reply | Four-piece completion | Three-piece completion | Verified states |
|---|---:|---:|---:|
| 22...a5 | 44.20 s, budget exhausted | 0.36 s | 26,317 |
| 22...Rd5 | 41.77 s, budget exhausted | 0.64 s | 43,325 |
| 22...Rf8 | No complete candidate | 0.14 s total before joining | 8,487 |

For the first two moves the pilot used profile 16, scale 3. Reducing
the tablebase cutoff from four pieces to three increased time searching
for a strategy against Rd5 from 2.25 to 3.30 seconds. It reduced
the remaining work to 104,402 guide steps. The four-piece run stopped
at the ten-million-step allowance. The three-piece runs had a larger
allowance but both used under 105,000 steps. This pair of examples
does not establish a generally optimal cutoff. Times exclude replay.

For 22...Rf8, the three-piece search on the entire branch still ran
out of slots at 50.7 million. After the forced 23.Bxf8, Black can
recapture with either knight or rook. Searching those positions separately
using profile 14 and scale 0 required 3,683,868 and 707 slots respectively.
The alternate profile and the split both changed, so the savings cannot
be attributed to just one.

The saved certificates and counts are sufficient for replay. To try
regeneration, use the adjacent [pilot](../../../pilot/) with local WDL and
DTZ files. The machine had partial table coverage. File availability
can affect which move the pilot proposes.

```bash
p=$week/recovery/strike/ten-g3/pilot
PILOT_CACHE=1 bash "$p/build.sh" "$t/pilot"
export WDL_PIECES=6 PILOT_PRUNE=6 PILOT_SIGN=1 PILOT_SIDE=white
base=$(cat "$d/../root")
k=${base}g3g4a5b4c3b4h8d8g4g5e7g6e3e4h7h6g5h6g7h6c1h6
for move in a7a5 d8d5; do
    bash "$p/run.sh" "$t/pilot" "$k$move" "$t/$move" 3 13000000 60000000 16 3
done
for move in g6f8 c8f8; do
    bash "$p/run.sh" "$t/pilot" "${k}d8f8h6f8$move" "$t/$move" 3 19400000 60000000 14 0
done
a=$t/pilot/white
"$a/join" "${k}d8f8" /dev/null /dev/null "$t/rf8" \
    "$t/g6f8/verified/manifest" "$t/g6f8/verified" \
    "$t/c8f8/verified/manifest" "$t/c8f8/verified"
for b in verify verifybits; do
    printf '%s\t1\n' "${k}d8f8" | "$a/$b" "$t/rf8"
done
```
