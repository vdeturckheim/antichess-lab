# The extra capture that defeats the 3.a3 plan on 3.a4

After **1.c4 b5 2.cxb5 d6 3.a4 Bh3 4.Nxh3 g5 5.Nxg5**, White has
checked wins against **19 of 21** legal Black moves. The two remaining
candidates in this experiment are **5...Na6** and **5...Nc6**.
This evidence leaves 4...g5, 3.a4 and 1.c4 open.

The [3.a3 strategy](../) plays 5...Qd7. Moving the a-pawn one square
farther changes the result after that move. Both 6.Nxf7 and 6.Nxh7 win.
After 6...Qxb5, the a-pawn is now close enough to capture the queen.
In both cases **7.axb5 is the only winning move**. The two independent
rule engines also verified Black wins after every other legal capture.

| White move | Black reply | Winning White move | Other White captures, all losing |
|---|---|---|---|
| 6.Nxf7 | Qxb5 | axb5 | Nxd6, Nxh8 |
| 6.Nxf7 | Kxf7 | Qb3 | Uniqueness untested |
| 6.Nxh7 | Qxb5 | axb5 | Nxf8 |
| 6.Nxh7 | Rxh7 | Qb3 | Uniqueness untested |

After 6.Nxf7 Qxb5, White must capture.

```text
8  r n . . k b n r
7  p . p . p N . p
6  . . . p . . . .
5  . q . . . . . .
4  P . . . . . . .
3  . . . . . . . .
2  . P . P P P P P
1  R N B Q K B . R
   a b c d e f g h
```

There is a reason to consider 5...Na6 separately. After 5...Nc6
6.bxc6 the board matches [the existing line](../../../a4/) with
4...Nc6 5.bxc6 g5 6.Nxg5. The move order does not automatically transfer
a verdict. The [4.gxh3 arm](../../../a4/) already has a Black win.

## Replaying and regenerating the evidence

The 25 [input trees](proofs.zst) have 54,447 nodes in total. The
[leaf results](proofs.tsv) and [reconstructed parents](combined.tsv)
use full opening history, outcome relative to the player to move, and
tree size. The 2,745-node strategy at 5...Qd7 chooses 6.Nxh7. A separate
row verifies 6.Nxf7. The replay script checks the exact sets of legal moves
and fails unless both engines agree with all signed rows.

```bash
w=bench/deterministic/week
d=$w/final/a3/transfer
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/replay.sh" "$t/week" "$t/replay"
bash "$d/discover.sh" "$t/week" "$t/search"
bash "$d/audit.sh" "$t/week" "$t/audit" | cmp - "$d/audit.tsv"
```

The optional [discovery pass](discover.sh) uses one native CPU worker.
The first 1.1-million-slot pass covered 16 replies. A 26-million-slot
pass added 5...Nd7 and exposed three equivalent openings of a subtree under
5...Qc8. One new search plus independent replay on all three histories
closed that move. The separate 5...Qd7 test enumerated both knight
captures and their replies. A budget limit carries no outcome.

## Salvaging exact moves

The [transfer tool](transfer.cpp) starts with a verified source tree,
plays only legal Black choices from it, and regenerates every White reply
at the target. It prunes inaccessible source replies. If part of a parent
fails, it keeps the largest complete subtrees below it, then checks all
of them under their actual prefixes. The [audit](audit.tsv) covers the
nine unresolved third moves at the 3.a3 checkpoint. It examines the
two captures of the bishop when 3...Bh3 is legal. Other moves, if any,
are outside this comparison.

For 3.a4 the audit recovered 132 nodes under 4.Nxh3 and 52,855 nodes under
4.gxh3. A stop is a traversal boundary such as an absent move, an unsafe
prefix or a terminal failure. Counts of stops and replayed nodes measure
reuse. They do not establish an opening verdict.
