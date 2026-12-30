# One remaining board shared by 14.f3 and 14.f4

**Two distinct positions still block this Black plan after 13.g4 g5.**
One follows 14.Kd1. The other is reached by both f-pawn pushes.
No outcome follows here for 14.f3, 14.f4 or their parent.

Use either capture order from [the g-pawn study](../README.md), then
continue after 13.g4 g5.

```text
14.f3 Rh8 15.f4 gxf4 16.g5 Rd8 17.Kf2
14.f4 gxf4 15.g5 Rd8 16.Kf2

8  . . . r . . . .
7  . . . . p p . p
6  . . k p . . . .
5  . . . . . . P .
4  . . . . . p . .
3  . . . . . . . .
2  . P . P P K . .
1  . N B . . B N .
   a b c d e f g h
```

Black to move. The rook spends White's extra tempo going to h8 before
d8. The two FENs agree through the halfmove clock of two. The fullmove
numbers are 17 and 16. Their preceding histories differ, so any future
winning strategy must pass each replay separately.

## What the certificates establish

After **14.f3 Rh8**, eleven of fourteen White choices were already
covered. The new trees give verified Black continuations against **15.b4**
and **15.Bh3**. On **15.f4 gxf4 16.Kf2**, Black wins via **16...e5**.
The two independent checkers agree on **872,571 states**, 494,148
decisions and a longest continuation of 142 plies. This earlier Kf2 has
a White pawn on g4 and a Black rook on h8. It is a different position
from the shared gap.

| After | White choices with direct Black witnesses | Further branches |
|---|---:|---|
| 13.g4 g5 | 12/15 | Kd1, f3, f4 |
| 14.f3 Rh8 | 11/14 | b4, Bh3, f4 |
| 15.b4 Ra8 | 15/15 | none |
| 15.Bh3 Kd7 | 14/14 | none |
| 15.f4 gxf4 | 14/15 | g5 |
| 16.g5 Rd8 | 14/15 | Kf2 |
| 14.f4 gxf4 | 14/15 | g5 |
| 15.g5 Rd8 | 14/15 | Kf2 |

The table counts direct certificates before connecting the subtrees.
The package adds 56 strategy trees and one DAG. It reuses 50 trees
and the 15.Kf2 DAG from the parent directory. Each has a positive
side-to-move sign with Black to play.

The [join tool](../../../../../bridge/join.cpp) traverses White's legal
choices and the Black moves supplied by these witnesses. Separate
joins from 14.f3 and 14.f4 reached 888,918 and 685,982 states respectively.
Each stopped at exactly one missing history. Using all inputs from
13.g4 g5 gave 880,154 visited states and two missing boards. The joint
traversal can reuse a different winning move at a common board, so
visits are neither additive nor a measure of proof quality. It outputs
only the first encountered history for a shared gap. The two individual
joins recover both histories. None produces a completed parent DAG.

## Replay on Linux

Use Bash, a C++23 compiler, the SQLite and zstd development files and
the zstd CLI from the project root. The checks need no tablebases,
GPU, external database or network.

```bash
week=bench/deterministic/week
d=$week/routes/shallow/h3/gpawn/f3
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/tools"
bash "$d/replay.sh" "$t/tools" "$t/check"
```

Set `PARALLEL=1` for two concurrent capture orders. For each order the
mailbox and bitboard verifiers independently replay all trees and DAGs
from the initial position. The script also regenerates the legal choices
in the table and checks all three joins. Inspect `main/coverage`,
`main/shared`, `main/joint.gaps` and their counterparts under
`alternate/` in the check directory. A successful script confirms the
exact **partial** result. Missing, repeated or budget-limited positions
receive no verdict. The two-candidate reduction is conditional on the
chosen moves and is local to this package.

## Search details

We first expanded the three missing White replies after 14...Rh8,
the two after 14...e5, and 15.gxh5 after 14...h5. For each, we
searched all pairs of the next Black and White moves. That gave 1,357
histories at 225,000 slots, profile 14, scale 0. After 14.f3 Rh8 15.f4
gxf4 we repeated this for 16.Kf2 and 16.g5, giving 608 histories at
313,000 slots, profile 13, scale 4. This made the rook route attractive
because the remaining positions could be shared with 14.f4.

`splits.csv.zst` uses the [parent format](../README.md), including
the prefix repetition diagnostic. The replay regenerates the exact
screened histories. `pilots.tsv` contains the history, engine, side,
sign, cutoff, slot limit, profile, scale, proof and disproof numbers,
expanded, used, reused, WDL probes, known probes, wall seconds, user
CPU seconds, peak resident KiB and exit status. A 119-million-slot
attempt on the shared gap stopped at proof number 6,084 and disproof
number 129,886. A failed pilot cannot settle a position.

The winning pilot used cutoff four, profile 14, scale 0, a 111,500,000
slot limit and 7,859,131 used slots. Packed completion used 5,613,473
calls at reset depth 50. `kf2.txt` contains raw diagnostics and per-stage
timings. To repeat the optional construction with Cargo and locally
available antichess tables, run the following after building the tools.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
WDL=/path/to/tables:/path/to/more bash "$d/generate.sh" \
    "$t/tools" "$t/pilot" "$t/regenerated"
```

The default uses the archived seed. `FRESH=1` rebuilds the proposal.
Different tables may affect completion. The fresh run on the original
worker regenerated the same DAG byte for byte. Both modes require the
two verifiers to agree.
