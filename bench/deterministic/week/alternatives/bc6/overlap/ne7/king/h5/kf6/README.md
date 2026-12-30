# Recovering a White strategy after 28...Kf6

**The parent position remains open.** In the [h5 line](../README.md),
28.Rxh3 Kf6 29.Ne2 leaves eight Black replies. The prior archive settles
five. This study tests the other three, **29...Kf7, 29...Kg6 and
29...Kg7**, by offering a knight with **30.Nd4**. Black must play
**30...exd4**. After **31.exd4**, Black can choose from 9, 8 and 9
moves respectively.

## What has been verified

Two independent replayers confirm [nine White wins](transposed.tsv)
among those 26 full histories. They cover **seven of 17 distinct
positions**. The 17 outstanding histories reach ten different boards.
All 26 arise after the same pawn capture. They have a zero halfmove
clock and no en passant right. The replayers check earlier repetitions
on each accepted path separately.

| Black move on move 31 | Verified White continuation |
|---|---|
| ...Ke8 or ...Ke7 | 32.Rf3 |
| ...Ke6 | 32.Nd5 |
| ...Kh5, ...Kh6, ...Kh7 or ...Kh8 | White must take the king with the rook. Black still has a pawn. |

The [streams](sign.tsv) numbered 1–7 supply these replies. Shorter
continuations from a second stream can change the unfolded size on
replay. Streams 8–12 cover deeper positions after **32.Rf3**. Three
handle **32...g4** by taking the king on the f-file, and two use
**34.Kc7** after **33.Nd5**. None settles the whole 32.Rf3 strategy.

Stream 13 solves a promotion race that stopped a pooled attempt. From
**29...Kf7 30.Nd4 exd4 31.exd4 Kf6**, the attempt reached

> 32.d5 Kf5 33.d6 Kf4 34.Rh1 g4 35.d7 g3 36.Nc6 Ke3
> 37.Rh5 Kd2 38.Kc7 Kc1 39.Kd6 Kc2 40.Ne5 g2.

**41.d8=B wins** from that history. It takes 210,913 White choices
over 327,857 distinct states, with maximum depth 134 plies. A table
lookup first suggested this promotion. The certificate plays every
branch to the end without consulting tables.

[Settings and costs](measurements.tsv) list the first twelve pilot
calls with six-piece WDL pruning and three-piece exits. Stream 13 used
the finish stage directly, starting with a one-line plan containing
only its full history. The direct search had a 2.2 million step cap.
The sign files give the complete history, result for the player to move,
unfolded visits, states, White decisions and maximum depth.

## Replay with no table files

Use Bash, C++23 and zstd on Linux.

```bash
w=bench/deterministic/week
d=$w/alternatives/bc6/overlap/ne7/king/h5/kf6
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/audit"
```

The script checks the streams and generates each of the three trades.
It then asks the joiner to build a fresh strategy for every legal Black
reply. Every complete stream must pass both the array and bitboard
checks. See `$t/audit/unknown` for the unresolved histories and FENs.

## Continuing an interrupted guide

The [adapter](checkpoint.inc) preserves the output of a bounded
depth-first traversal when it stops. A later invocation reads the same
history and side, rebuilds the visited set and follows each saved legal
choice until the checkpoint ends. It then runs the guide with its new
budget and available tables. This saves work when an expensive attempt
stops because a table is missing. The search caches themselves are
rebuilt. A failure inside a costly choice can still repeat that work.

A checkpoint can contain an unverified or unproductive policy. The
adapter refuses a different root, an illegal choice, a partial line or
extra moves. It keeps the original repetition and active-path guards.
A complete stream is only accepted after both external replays.
Checkpointing here covers clean guide stops. A crash can leave a
`partial` file, which the adapter does not accept as a checkpoint.

Set `WDL` to colon-separated antichess table directories. The [pilot
build](../../../../../../../recovery/strike/ten-g3/pilot/build.sh) uses
Rust and C++. No tables are distributed here.

```bash
bash "$w/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/build.sh" "$t/pilot" "$t/adapter"
bash "$d/test.sh" "$t/pilot" "$t/adapter" "$t/test"
```

The small control interrupts the guide after a 4,096-step budget on the
...Kh6 example, then replays the prefix and completes the strategy.
On a shared GB10 machine it restored 14 choices. Both strategies passed
both verifiers with 1,166 states and 683 choices. Tampering with the
history and replacing the first move with `a1a1` both caused rejection.
See [the control data](control.tsv). Two paired passes cannot
establish a speedup.

To try a larger search, the [pooled input](pooled.zst) has 244 histories
from the three trades and the five earlier siblings plus the seven
subproofs. When two histories propose different White choices for the
same board, this experiment keeps the first. Search depends on local
table coverage. Exit 2 means open and preserves a checkpoint.

```bash
bash "$d/attempt.sh" "$t/pilot" "$t/adapter" 12500000 "$t/first"
# After an open result, add any missing tables to WDL and use a new directory.
RESUME_DIR="$t/first/stream" bash "$d/attempt.sh" \
    "$t/pilot" "$t/adapter" 34500000 "$t/next"
```

### Limits of the search experiment

The [pooled attempts](attempts.tsv) count proposed moves. Rows which
restore a prefix include all of its moves in the final count. A guide
step includes bound search or a table query. The budget test increments
its counter before stopping, so a budget stop reports one extra step.
The first three rows used a prototype that retained the incomplete stream
and checked legal moves during restoration. The packaged adapter adds
explicit history and side checks. The larger misses remain useful
examples of when a checkpoint can save recomputation.

The first interruption was at the 41.d8=B position above. After adding
single-promotion tables and restoring the stream, the next missing
material class had two Black kings and a White king, rook and two knights.
A second restart supplied pawnless WDL tables. A separate fresh search
used additional distance-to-zeroing (DTZ) tables. This changes the
candidate choices, so total stream size and runtime can change. The
[table ledger](tables.tsv) lists the supplementary files by name and
length from the [public archive](https://tablebase.lichess.ovh/tables/antichess/).
It is an input inventory. Replay of the certificates needs none of them.
These shared-machine measurements do not compare hardware throughput.
