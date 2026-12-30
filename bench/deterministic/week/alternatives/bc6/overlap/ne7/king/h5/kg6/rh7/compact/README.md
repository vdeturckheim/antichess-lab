# Sharing six-piece endings after 29.Rh7

The [original conditional win](../) supplies seven branches after
**28...Kg6 29.Rh7 Kxh7 30.Kc7**. Two moves, **30...Kg7** and
**30...Kh6**, account for 747 of 881 histories. They lead to many of
the same six-piece positions. We optimized these two branches jointly
and kept all 134 histories on the other five branches unchanged.

```text
After 30...Kg7             After 30...Kh6
8  . . . . . . . .        8  . . . . . . . .
7  . . K . . . k .        7  . . K . . . . .
6  . . . . . . . .        6  . . . . . . . k
5  . . . . p . p .        5  . . . . p . p .
4  . N . . . . . .        4  . N . . . . . .
3  . . . . P . . .        3  . . . . P . . .
2  . . . . . . . .        2  . . . . . . . .
1  . . . . . . N .        1  . . . . . . N .
   a b c d e f g h           a b c d e f g h
White to move              White to move
```

The shorter policy meets **30...Kg7 with 31.e4**, blocking the e-pawns
immediately. It still meets **30...Kh6 with 31.Kd7**. The policy with
the most sharing uses **31.Kd7** against both moves.

| Policy | ...Kg7 histories / exits | ...Kh6 histories / exits | All histories | All distinct exits | KNNPvKP exits |
|---|---:|---:|---:|---:|---:|
| [Original](original.tsv) | 451 / 116 | 296 / 109 | 881 | 158 | 105 |
| [Short](short.tsv) | 168 / 75 | 326 / 96 | **628** | 144 | **98** |
| [Shared](shared.tsv) | 481 / 99 | 321 / 93 | 936 | **140** | 99 |

Each exit is a distinct board and side to move. Captures reset the
quiet clock and no en passant square survives at these exits. The
global column counts a position only once even when several replies
reach it. A complete terminal proof still has to pass replay from
every relevant history. We have no measurement here of the time to
produce those terminal proofs.

## Search method

[cover.cpp](cover.cpp) starts with the [retrograde arrays](../../rook29/).
It builds a directed graph with seven-piece internal positions and
six-piece endpoints. White edges are restricted by the candidate
moves and local ranks. Each legal Black reply counts against the
parent even when that reply leads outside the candidate graph.
Missing probes cannot justify an exit.

The search tests a proposed set of allowed exits by propagation.
Mark only the allowed endpoints first. A White position becomes
marked when any child is marked. A Black position requires every
child. Recording the first successful White move at each step
prevents a cycle from supplying its own justification.

The 46 distinct exits from the five fixed branches are free to reuse.
Each additional exit costs 100 units. We charge extra for KNNPvKP
because its promotions can introduce another knight. The weights are
search preferences. The algorithm tries deleting endpoints in
different orders, keeping a deletion when both roots remain marked.
The best set found need not be minimal.

| Setting | Short | Shared |
|---|---:|---:|
| Graph vertices including a failure sentinel | 3,025 | 12,831 |
| Deletion rounds | 1,590 | 1,125 |
| Additional charge per KNNPvKP | 30 | 20 |
| Additional links among known positions | 0 | 722 |
| [Search times](times.tsv), seconds | 3.19 | 5.57 |

The short run fixes both White choices on move 31 and restricts
quiet moves to decreasing local ranks. The shared run considers
31.Kd7 and 31.e4 where available, also allowing equal ranks for
the first 21 plies and adding links between existing vertices.
The [short](short.search) and [shared](shared.search) logs record
the score improvements. Both searches logged one missing
table file, KRPvKNP.gtbw. No final path depends on it.

## Recheck both policies

Use [these 16 WDL files](tables) and the prerequisites from the
[parent experiment](../). Each archived policy is replayed with
bitboard and mailbox move generation for all four opening histories.
The two implementations share the tablebase probe. The result
depends on the WDL labels and leaves 1.c4 unresolved.

```bash
d=bench/deterministic/week/alternatives/bc6/overlap/ne7/king/h5/kg6/rh7/compact
t=$(mktemp -d)
export WDL=/absolute/path/to/antichess/tables
bash "$d/replay.sh" "$t/replay"
```

With a wider table collection, the optional second argument reruns
the optimizer and compares both policies byte for byte. Point it at
the output of [the layer experiment](../../rook29/reproduce.sh).

```bash
bash "$d/replay.sh" "$t/rebuild" /absolute/path/to/layer/directory
```

The optimizer uses the seed 741991. Table coverage, the cached arrays
and the standard library's shuffle implementation can affect the
generated choices. We tested both commands with GCC 13.3.0 on a GB10
CPU and a prebuilt Rust library via `GUIDE_LIB`. Timings include
compilation of the C++ programs for both commands. The individual
search rows measure just the strategy selection process including
loading its arrays. No GPU work was required.
