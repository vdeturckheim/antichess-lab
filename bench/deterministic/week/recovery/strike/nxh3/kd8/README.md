# White can hold against 19...Kd8

After 17.f3 Rxf3 18.gxf3 Rh3 19.Nxh3, **19...Kd8 cannot force a
Black win**. White can play **20.Nf2** and avoid defeat against every
legal Black reply. White might win or draw. This result leaves
19...Bd7, other earlier choices and the opening itself unresolved.

```text
8  . . b k . . . .
7  . . p . . . . .
6  . . . . p . . .
5  . . . . . . . .
4  . . . . . . . .
3  . . . . . P . .
2  . . . P P N . .
1  . . . . K B . .
   a b c d e f g h     Black to move after 20.Nf2
```

The nine Black replies are 20...e5, c6, c5, Bb7, Ba6, Bd7, Ke8,
Kd7 and Ke7. The [earlier experiment](../README.md) verified three
of these replies individually. The full policy covers all nine in
one graph. The two methods need not choose identical White moves.

## Two transpositions after 19...Bd7

Both rows end at a direct Black child of the checked root. The replay
compares both complete legal histories with two implementations.

| Alternate move order | Covered move order |
|---|---|
| 19...Bd7 20.Nf2 Kd8 | 19...Kd8 20.Nf2 Bd7 |
| 19...Bd7 20.Nf2 Bc8 | 19...Kd8 20.Nf2 Ke7 |

White therefore holds against these two replies as well. Together
with [20...Bc6 and 20...c5](../README.md), these checks exclude
four of the fourteen Black replies after 19...Bd7 20.Nf2. No
conclusion follows for the other ten.

## Independent checks

`root` records the complete history through 20.Nf2. The mailbox and
bitboard implementations reconstruct the legal move list from the
standard initial position and verify the complete policy. Their
counts agree.

| Distinct states up to the stated symmetries | White choices | Black moves checked | Terminal White wins |
|---:|---:|---:|---:|
| 37,427,813 | 25,022,640 | 141,147,948 | 670,775 |

The stream contains one byte per White choice. Both checkers make
a breadth-first traversal starting from the actual position. Each
new nonterminal White board consumes a zero-based index into legal
moves in lexicographic UCI order. All Black moves are taken in that
order. The checkers reject an illegal index, missing or trailing
moves, or a terminal Black win. A repetition or clock draw also
prevents Black from winning.

### Why the graph can share symmetric positions

Above four pieces and on any board with an en passant marker, both
checkers compare the exact placement, side and marker. At four pieces
or fewer without en passant they can additionally identify legal
symmetries that preserve the player to move and the piece colors.

* With a pawn on the board, reversing the files preserves forward
  motion, captures, double moves, en passant geometry and all five
  promotion types.
* Without pawns, all eight symmetries of the square preserve the
  antichess moves and terminal conditions. Kings are non-royal
  and there is no castling.

All boards equivalent to an already checked board inherit its safe
continuation by applying the same transformation to the moves.
The two implementations compute the equivalence classes independently.
One uses square coordinates, the other moves bits by file reflection
and quarter turns. They need agree only on which boards are equivalent.
Both follow the orientation encountered first in the search.

The raw generator logged 36,762,892 visited states. It stops before
enqueuing a position where White has lost its last piece. The checkers
include those terminal states, which explains their higher count.

### Replay

From the checkout root on Linux with a C++23 compiler, Bash and zstd,
use a fresh directory. The script compiles both checkers and runs them
sequentially. It needs no tablebases or search state.

```bash
d=bench/deterministic/week/recovery/strike/nxh3/kd8
t=$(mktemp -d)
bash "$d/replay.sh" "$t/check"
```

### How the policy was found

A CPU depth-first proof-number search attempted to prove a Black win
with a cutoff for unfavorable positions in the four-piece tables.
It expanded 25,675,214 positions in 28,186,414 slots. Its failure
suggested candidate White moves at 31,143 leaf histories.
Those hints are in `seeds.zst`. A failed search, table hit or repeated
position cannot by itself establish the claim.

The proposal generator used the hints as starting choices, replayed
all Black responses and filled in the missing White policy. It favored
earlier destinations, captures and restricted replies. It used local
WDL hints to order choices, as in the [five-reply experiment](../README.md).
No verifier accepts any WDL value as evidence.

A control preserving every orientation ran up against a 48,000,000-state
allocation with around five million queued positions. Its unfinished
prefix has no verdict. The symmetry run also needed a restart, from a
35-million-entry trial to a higher limit. It reached a closed policy
in 25,022,640 raw bytes, or 8,951,240 bytes after zstd compression. These are observations on one
line. They do not estimate a speedup on arbitrary antichess positions.

The optional regeneration uses Cargo and local antichess WDL files.
Set `WDL` to the absolute table directory or a colon-separated list
of directories. Use the [Lichess antichess tables](https://tablebase.lichess.ovh/tables/antichess/)
through five pieces. The file `additional.sha256` identifies five of the five-piece
tables used during completion. The four-piece set alone was insufficient.
Tables are excluded from this repository. Incomplete coverage can change the policy or prevent
discovery. To rerun both the seed and proposal stages, use

```bash
bash "$d/replay.sh" "$t/regenerate" --regenerate
```

For a restart, `PREFIX_FILE` can name an absolute path to an earlier
uncompressed policy prefix. The generator replays those bytes to
restore its frontier, then appends choices to a new output. The
script requires byte equality with the checked policy.
