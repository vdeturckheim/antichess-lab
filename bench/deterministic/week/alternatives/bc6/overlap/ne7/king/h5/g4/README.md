# 28...g4 gives White an immediate route to six pieces

White wins by **29.e4**. The key is to fix both e-pawns before
the rook disappears. After 29...gxh3 30.Nxh3, both captures forced,
Black has only king moves. The result holds for both [opening
histories](sign.tsv), one with 8...b5 and one with 8...c5.

After 28...g4 White sees the following position.

```
1K6/5k2/8/4p3/1N4p1/4P2R/8/6N1 w - - 0 29
```

After 30.Nxh3 the position has six pieces.

```
1K6/5k2/8/4p3/1N2P3/7N/8/8 b - - 0 30
```

With [28...Kg7](../kg7/) and the earlier certificates, this brings
coverage to **nine of the ten** legal replies after 28.Rxh3. The
remaining reply is 28...Kg6. This count says nothing about the share
of search work still required, or the value of 1.c4.

## Discovery and exact checking

We searched for the tactic used against [28...Kg7](../kg7/), this time
immediately after the g-pawn advance. Twelve histories reached the
specific capture sequence ...gxh3 Nxh3. In this restricted scan only
29.e4 produced a favorable result for White in the six-piece WDL
table. See the [raw search hints](hints.tsv). The side to move there
is Black. The codes are −1 for a loss for Black, +1 for a win and 2
for another table result. These hints cannot establish the value of
alternative first moves, which may have other continuations.

We supplied the [single entry path](entry) to the endgame guide, which
uses WDL and DTZ tables only to suggest choices. The completed move
stream covers every opponent reply down to the rules of antichess.
Independent replay checks mandatory captures, promotions, terminal
positions, cycles, repetition and quiet draw risks without any tables.

The first traversals exhausted their budgets. Two resumptions preserved
earlier legal decisions. After resolving gaps with additional five-piece
tables, a complete candidate contained 35,076,011 states. A repair pass
replaced 2,496 decisions with shorter continuations already in the
graph. A final bounded search changed two more choices. This brought
the maximum quiet depth below the rejection limit. The checked strategy
contains **29,226,740 states and 17,701,313 White decisions**. The
longest branch is 252 plies.

## Independent replay

Use Bash, C++23, zstd and the compiled week tools. Run from the
repository root with WEEK_BIN pointing at those executables. The
optional WHITE_DAG_BIN selects an existing pair of White verifiers.

```bash
d=bench/deterministic/week/alternatives/bc6/overlap/ne7/king/h5/g4
t=$(mktemp -d)
bash "$d/replay.sh" "$WEEK_BIN" "$t/check"
```

The [decision archive](choices.zst) occupies 9,113,941 bytes.
The decompressed rank stream recovered the original decisions byte
for byte. The [measurements](times.tsv) include the replay under both
histories with independent array and accelerated bitboard checkers.
The original bitboard checker also ran on the first history.

## Search settings

The [guide tools](../../../../../../../recovery/strike/ten-g3/pilot/)
used `PILOT_SIDE=white`, `PILOT_SIGN=1`, `PILOT_PRUNE=6`,
`WDL_PIECES=6`, `PILOT_DEFER_MISSING=1` and `PILOT_MERGE=first`.
The key is the first field of the first row in sign.tsv. For each pass
through filled, the plan is [entry](entry). The final two passes
take the key itself as the only plan record.

| Stage | Tool | Guide budget | Additional arguments and settings |
|---|---|---:|---|
| guided | finish | 37,200,000 | Direct six-piece entry |
| resume | finish | 73,000,000 | PILOT_RESUME_PREFIX=guided/prefix |
| rr | finish-small | 82,000,000 | PILOT_RESUME_PREFIX=resume/prefix |
| fix | finish-small | 23,900,000 | PILOT_RESUME_MOVES=rr/unfinished |
| filled | finish-small | 23,900,000 | Same input with NNPvKQ and NNPvKR WDL added |
| heal | finish-small | 19,000,000 | PILOT_RESUME_MOVES=filled/1.dag and PILOT_GRAFT=96 |
| fresh | finish-small | 21,500,000 | PILOT_RESUME_MOVES=heal/1.dag, PILOT_REPLAN=1, PILOT_REPLAN_QUIET=99 and PILOT_RESET_DEPTH=14 |

The settings in the last column are per invocation. This experiment
used KNNPvKP WDL and DTZ and smaller antichess tables. The first
prefix had 23 missing decisions. NNPvKB, NNPvKK and NNPvKN WDL
supplied the missing coverage before resume. Six different late
decisions remained through fix. Exit 2 in the measurements records
a budget stop, and exit 3 records a full traversal with unresolved
decisions. Table availability and ordering affect discovery. The
archive replay is independent of these settings. Timings are from
a shared GB10 machine and exclude table transfers.
