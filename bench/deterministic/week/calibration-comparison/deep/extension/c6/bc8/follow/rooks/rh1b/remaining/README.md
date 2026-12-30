# Black wins after 32.Kd3

In the [1.c4 c6 rook line](../../rh1/) after **30.Rh1 Rh4 31.Rxh4 Ng5
32.Kd3**, Black can force a win with **32...Kd7**. Both checkers replayed
the [full history](parent.tsv) through a strategy with 4,246,576 distinct
states, 2,737,478 Black decisions and a maximum continuation of 212 plies.
The result applies to 32.Kd3. White has other choices on move 32.

The [earlier trees](../../rh1/knight/) cover seventeen White replies to
32...Kd7. [Seven prior DAGs](../) cover 33.Rh3 and six of the nine
moves after 33.Rh2 gxh2. The three [new certificates](verified.tsv)
complete the last branch.

| File | Remaining move and Black response | States | Black decisions |
|---|---|---:|---:|
| 1.zst | 34.Kd2 Nf3 | 2,623,562 | 1,690,572 |
| 2.zst | 34.Kc4 Ne6 | 1,628,116 | 1,045,611 |
| 3.zst | 34.Kc3 Ne4 | 2,904,349 | 1,867,825 |

## Why the last branch closed

Here is the position after 34.Kc4 Ne6, with White to move.

```text
8  . . . . . . . .
7  . . . k p p . .
6  . . . . n . . .
5  . . . . . . . P
4  . . K . . . . .
3  . . . . . . . .
2  . . . . . . . p
1  . . . . . . . .
   a b c d e f g h
```

A [direct four-piece pilot](pilots.tsv) ran out of space at 130 million slots. At
242 million it still reported disproof number 8. Those two runs alone
took 31.22 and 38.59 seconds on a single low-priority CPU thread.

Four of the nine White choices can reuse known strategies. After 35.Kb3,
35.Kc3 or 35.Kd3 the board matches a continuation of 34.Kc2 Ne6.
After 35.h6 it matches 34.h6 Ne6 35.Kc4. Each incoming history must still
pass the clock and repetition checks. Importing the two existing DAGs
yielded 1,307,239 states and five missing decisions in 8.94 s.

| New White move | Selected Black reply | Pilot slots used |
|---|---|---:|
| 35.Kb4 | h1=N | 1,325,167 |
| 35.Kb5 | h1=N | 1,102,405 |
| 35.Kc5 | Nxc5 | 956 |
| 35.Kd4 | Nxd4 | 987 |
| 35.Kd5 | h1=N | 226 |

Running these proposals through the ordinary resume order failed when a
hint disagreed with the imported move. The [discovery script](graft.sh)
moves one call in a temporary copy of the completion program. It decodes
the earlier strategy first, then keeps the first action when adding new
hints. The completion stage took 4.59 s. That excludes the pilot searches,
import and verification. All strategies still have to pass both unmodified
rule engines from the opening. This example shows one way to get past a
search stall. It does not measure a general speedup.

## Replay from the repository root

No tablebase files are needed for replay. The first step reconstructs
the parent from the archived strategies. The script checks each new leaf,
requires an empty gap list, and runs both rule engines on the combined DAG.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1b/remaining
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/replay.sh" "$t/week" "$t/result" |cmp - "$d/parent.tsv"
```

[The signed rows](parent.tsv) contain the opening history, result relative
to the player to move, unfolded node count, distinct states, decisions and
height. The parent has a positive sign because Black is to move. Each new
leaf has a negative sign because White is to move. On one GB10 CPU thread,
the replay including recomposition took 115.66 s with a peak RSS of
1,173,760 KiB.

## Same board through 32.Rh2

The two routes 32.Kd3 Kd7 33.Rh2 gxh2 and 32.Rh2 gxh2 33.Kd3 Kd7 reach
the same board with quiet clocks of zero and two. The shared checkers
replay 3,717,528 states using the stricter clock and check both histories.
The original checkers also replay the second route starting one ply earlier
to validate the decision 33...Kd7 itself. The [earlier search](../../rh1/knight/)
already had a 211-node Black win via 33...Ne4. The extra strategy adds no
new White move to the coverage count.

```bash
bash "$w/bridge/transpositions/build.sh" "$t/multi"
bash "$d/transfer.sh" "$t/week" "$t/multi" "$t/result" "$t/other" |cmp - "$d/transfer.tsv"
```

## Optional rediscovery

Set WDL to absolute colon-separated local table directories. The two
full searches used a four-piece exit, profile 14, scale 0 and a
130-million-slot limit. The pilot used 55,299,903 slots for 34.Kd2
and 92,524,971 for 34.Kc3. Both completion passes resumed from a prefix.
The 34.Kc4 search reuses two checked strategies as described above.
Different table coverage may change the proposals and the resulting bytes.

```bash
bash "$w/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
WDL="$WDL" bash "$d/discover.sh" "$t/pilot" "$t/search"
```
