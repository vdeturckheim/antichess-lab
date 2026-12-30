# Two knight moves rule out 9...f6 as a Black win

[Further analysis of 9...Qa8](../qa8/) rules out one Black choice each after 10.g3 and 10.Na3.

**White can prevent defeat with either 10.Nh3 or 10.Nf3.** These are
non-loss certificates. White might still win. Neither an exact draw
nor the outcome of 2.d4 follows from this result.

```text
1.c4 Nc6 2.d4 Nxd4 3.Qxd4 g5 4.Qxa7 Rxa7 5.Bxg5 Rxa2
6.Rxa2 b5 7.cxb5 Ba6 8.Bxe7 Nxe7 9.bxa6 f6
```

The [earlier experiment](../) verified White wins after 16 of Black's
20 choices at move nine. With f6 eliminated as a winning attempt,
**Qa8, Bh6 and Rg8** are the remaining candidates for a Black win.
Three move orders reach the position before 9...f6. All certificates
below were checked against each one. In the fourth order in the
earlier study the queen already moved to a8.

| Black move | White choices with proven Black wins | Other evidence |
|---|---:|---|
| 9...f6 | 10/22 | White can avoid defeat in two ways |
| 9...Bh6 | 15/22 | Seven remain open |
| 9...Rg8 | 17/22 | Five remain open |

The earlier 9...Qa8 policy still has the smallest known list here,
four gaps. The five after Rg8 are Nf3, Na3, g4, g3 and f3. The
[Black trees](black.zst) have 9,306 nodes over 42 histories per
move order. This archive keeps them separate from the safety proofs.

## What the certificates check

| White move | States | White choices | Black edges | White terminals | Material exits |
|---|---:|---:|---:|---:|---:|
| [10.Nh3](g1h3.moves) | 6,169 | 2,934 | 3,321 | 306 | 93 |
| [10.Nf3](g1f3.moves) | 7,732 | 3,669 | 4,176 | 374 | 141 |

The [verifier](verify.cpp) compiles against the separate mailbox and
bitboard rules engines. Both enumerate every legal Black move, plus
one legal White move at each White decision. They traverse positions
in breadth-first order. Each newly encountered position consumes one
byte. Values below 253 select a White move by zero-based index in
sorted UCI order. The other codes are 253 for a terminal White win,
254 for all Black moves and 255 for an independently checked material
exit. The identity includes piece placement, turn and en passant.
Ignoring draw clocks is conservative for this bound. Any repetition
or clock draw is safe for White. An infinite path without a Black
terminal also cannot prove a Black win.

### Why the material exit is safe

White has one bishop. A Black bishop on the opposite color can never
be captured. If Black takes the last White piece, White wins. Until
then, Black pawns cannot change files, since a capture would take
that last bishop. The remaining Black winning condition to exclude
is stalemate.

The [blocker test](material.hpp) tries every possible location of
the surviving Black bishop on its square color. For a stalemate,
each adjacent diagonal square on the board must be occupied by a
Black piece. An empty square allows movement. An enemy occupant
allows a capture. The test recursively assigns those blockers and
their own required blockers.

* Rooks, bishops, queens and kings need every adjacent destination
  blocked by a friendly piece. Knights require all their jump targets
  blocked the same way.
* A Black pawn requires its forward square occupied. The lone White
  bishop may serve as that blocker on its own color. The test can
  ignore possible pawn captures and still overestimate stalemates.
* Each pawn may remain on its file at its current rank or lower,
  or may promote to a knight, bishop, rook, queen or non-royal king.
  The last two have the same adjacent requirements. A promoted piece
  can be placed anywhere for this test.

Unneeded pieces may disappear. The test even allows the White bishop
to stay unplaced. If any blocker arrangement succeeds, the verifier
rejects the exit. The two builds share the recursion and independently
compute movement masks and examine required squares in opposite
orders. The [synthetic checks](examples.cpp) include a Black bishop
on a1 blocked by a Black pawn on b2 that White blocks from b1.
Opposite colors alone fail to rule out this stalemate.

## Repeat on Linux

From the repository root, no tables or GPU are required.

```bash
week=bench/deterministic/week
d=$week/recovery/nd4/advance/bxa6/next
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/out"
```

Both verifiers must match [all six records](sign.tsv), reject a
truncated stream and reject a false material exit at the root. Replay
also checks all 126 finite trees. The [measured wall time](replay.time)
includes compilation of the two policy verifiers, the example tests
and all replays, excluding the week build.

To reproduce discovery and compare the certificate bytes, run

```bash
bash "$week/alternatives/d5/build.sh" "$t/bin/jobs" "$t/shared"
bash "$d/regenerate.sh" "$t/shared" "$t/new"
```

The [search trials](trials.tsv) include the original Bh6 and Rg8
splits, followed by fresh probes of their gaps and every reply to f6.
The [extractor](pick.cpp) uses a more selective bishop heuristic
during search. A failed Black search merely proposes a White policy.
The [extraction measurements](pick.tsv) record time and memory for
one low-priority CPU process per trial on a shared GB10. Search
cutoffs, heuristic labels and timeouts never certify a result.
