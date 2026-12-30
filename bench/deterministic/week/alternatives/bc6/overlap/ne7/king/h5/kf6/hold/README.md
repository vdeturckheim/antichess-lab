# The knight trade against 29...Kf7

In the [position after 28...Kf6](../../open), White can try **29.Ne2**.
Black has eight answers. The [earlier study](../../README.md) covered
five. This archive adds **29...Kf7**, bringing the checked total to six.
It leaves 29...Kg6 and 29...Kg7 open here. This is one endgame in one
line of 1.c4 Nc6 2.b4.

After **29...Kf7 30.Nd4**, Black must play **30...exd4**. White chooses
**31.exd4**. Now Black can move the king to any neighboring square or
advance the g-pawn. The [nine White certificates](donors.tsv) cover
all those answers. Each starts at the beginning of the game, including
the earlier promotion to a second White king.

On **31...Kf6**, offering the knight again with **32.Nc6** avoids
the difficult [32.d5 promotion race](../race/README.md). The archived
32.Nc6 continuation contains 951,504 distinct states and 610,381 White
decisions, with a longest branch of 126 plies.

## Rebuild the parent from the nine streams

Use Linux with Bash, C++23, zstd and the prepared week executables.
Run from the repository root. The optional WHITE_DAG_BIN points to a
directory with join, verify and verifybits. Replay needs no tablebases.

```bash
w=bench/deterministic/week
d=$w/alternatives/bc6/overlap/ne7/king/h5/kf6/hold
t=$(mktemp -d)
bash "$d/replay.sh" "$WEEK_BIN" "$t/check"
```

[The archive](all.zst) contains nine concatenated rank streams.
[The index](parts.tsv) gives each starting history and byte length
after decompression. Forced White moves take no bytes. The script
regenerates the legal replies and decodes the streams. It runs both
independent verifiers on every source, then assembles two parent
strategies and runs both verifiers on each. The check includes cycles,
repetition history, the draw clock and every legal Black reply. The
expected results are in [first.tsv](first.tsv) and [f7.tsv](f7.tsv).

| Proposal | Assembly seconds | Assembly peak KiB | Both checks, seconds | Total seconds | Unique states | White moves | Longest line |
|---|---:|---:|---:|---:|---:|---:|---:|
| join | 19.97 | 777,024 | 24.41 | 44.38 | 2,552,180 | 1,638,546 | 192 |
| first choice | 4.60 | 99,840 | 28.01 | 32.61 | 2,553,321 | 1,639,305 | 192 |

[Raw timings](join.tsv) measure one sequential run per method on a
shared GB10 host with the same nine files and ordering. Totals start with
previously verified DAG inputs and exclude decoding and search. Replaying
the whole package from compressed inputs, including builds and rechecking
all nine donors, took 130.96 seconds and peaked at 781,760 KiB in one run.
Resource contention varied. These figures describe this example only.

[merge.cpp](merge.cpp) reads each complete source using its own move
choices. It stores the first White decision seen for each exact board,
including side to move and en passant square. It uses the approach
histories to supply missing White moves above the sources. Here it saw
446 conflicting choices across the nine streams. The first-choice rule
reduced the assembly cost and produced 759 more White decisions. It can
miss a valid combination. A merged stream is a proposal until it passes
both checks with the actual root history.

## Search controls

To repeat the search experiment, also install the local antichess
tables and set WDL to the colon-separated directories. Use the
[pilot](../../../../../../../../recovery/strike/ten-g3/pilot/README.md)
toolchain including Rust. No table files are in this archive.

```bash
p=$w/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
bash "$d/build.sh" "$t/pilot" "$t/tools"
WDL_PIECES=6 bash "$d/test.sh" "$t/pilot" "$t/tools" "$t/control"
```

The first three donors used a three-piece provisional cutoff, profile
14, scale 6, 5.3 million slots. The next five used four pieces, 14/6
and 2.8 million slots, with quiet White pawn moves suppressed during
planning. The g-pawn donor used four pieces, 14/6 and 4.4 million slots.
The guide still has to complete every table exit with legal moves.

The paired control targets 31...Kf6 with and without suppressing quiet
White pawn moves at six pieces or fewer. SLOW_PAWNS is a bit mask.
Bit 1 suppresses quiet pawn moves, bit 2 quiet promotions and bit 4
moves rejected by the WDL filter. Compulsory captures and all opposing
moves remain available. These restrictions can miss a winning line.
A failed search cannot establish a loss or draw.

Both modes found 32.Nc6 with a four-piece cutoff. In the
[paired runs](control.tsv) the timing order reversed after the set of
available distance-to-zeroing tables changed. The useful observation is
the winning move. The experiment gives no stable speed advantage to the
pawn restriction. The initial prototype lacked the explicit en passant
guard in select.inc. The control contained no en passant captures.

Finally [forest.cpp](forest.cpp) shares the guide's move cache across
nearby roots. Each root gets an empty traversal map and a standalone
stream for verification. The second half of test.sh checks two neighbors
in the 29...Kg6 line. Reusing a cached decision can fail for another
history, so the two independent replays remain necessary.
