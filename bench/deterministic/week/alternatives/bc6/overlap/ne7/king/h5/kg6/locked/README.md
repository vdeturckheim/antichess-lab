# A conditional safety policy after 32...Kh6

**Conditional result for 32...Kh6.** Follow the [h5 line](../../README.md)
through 28.Rxh3 Kg6 29.e4 g4 30.Ne2 gxh3 31.Kc7 h2 32.Nd5 Kh6.
The [entry](probe) retains every ply from the opening.

```text
8   . . . . . . . .
7   . . K . . . . .
6   . . . . . . . k
5   . . . N p . . .
4   . . . . P . . .
3   . . . . . . . .
2   . . . . N . . p
1   . . . . . . . .
    a b c d e f g h   White to play

8/2K5/7k/3Np3/4P3/8/4N2p/8 w - - 2 33
```

Both rules engines replayed the same Black policy. At each reachable
seven-piece board, White gets every legal move and Black gets one
specified legal move. Play either stays in the graph or reaches a first
capture that resets the quiet clock. At that boundary the engines call
the **same** six-piece giveaway WDL probe. They reject missing probes
and any label for a forced White win. They also reject any earlier
terminal White win. Cycles cannot establish a win. Staying in this graph
is sufficient to prevent a terminal White win before the first capture.

| Count from both checks | Total |
|---|---:|
| Reachable states including six-piece exits | 21,291,743 |
| Black decisions | 13,194,830 |
| White legal moves traversed | 31,606,161 |
| Earlier terminal boards | 0 |
| Six-piece exits labeled Black win | 1,356,709 |
| Six-piece exits with a draw or 50-move-dependent label | 1,933,445 |
| Unavailable probes at these exits | 0 |

**Interpretation.** Accepting the WDL tables, the shared Rust probe and
its 50-move convention, Black can avoid a loss in this position. The
[probe](../../../../../../../../../../cluster/leaf/guide.rs) maps
ordinary draws, cursed wins and blessed losses to one code. The checkers
do not split these labels. They do not follow the six-piece endings to
terminal boards. An attempted table-free safety policy stalled on a
four-man position where a quiet move changed this label. We do not
count the conditional result as a fully verified win, draw, or closure of
any earlier branch.

## Why the king promotion mattered

After 33.Kd7 h1=K the white e4-pawn and black e5-pawn block each
other until a capture. The other five pieces are one white king, two
white knights and two black kings. Every quiet move keeps this material
and pawn pair fixed. There are

```text
62 × C(61, 2) × C(59, 2) = 194,130,060 placements
```

with two choices of side to move. [layer.cpp](layer.cpp) seeds both
turns at compulsory captures using six-piece WDL. White needs one
favorable capture. Black must have only favorable captures for White.
It also seeds any White stalemate. Reverse quiet moves then propagate
ranks until no more states enter the set. Each White predecessor needs
one ranked child. A Black predecessor needs all of them. The last wave
was rank 40, well inside the 99-ply bound used after the promotion.

Only two of the 51 sampled continuations with 32...Kh5, ...Kh6 or ...Kh7
and a legal 33...h1=K entered this White set. They were ...Kh7 33.Nc1
and ...Kh5 33.Ng3. The seemingly natural ...Kh6 33.Kd7 did not.
These samples helped choose ...Kh6. The [replay](replay.sh) checks
every White reply after ...Kh6, including moves that compel a capture
before promotion.

## A trap when backing up the ranks

[runup.cpp](runup.cpp) adds one layer for each black pawn square g2,
h2, g3, h3 and g4. Each adds 6,262,260 placements, again for both turns.
A pawn push can use the previous layer immediately. The distance rank
restarts there. The search screened four White moves after 29.e4 g4.

| White's move and Black's capture | Only quiet king promotions | Also check immediate promotion captures | Same, credit every missing six-man probe to White |
|---|:---:|:---:|:---:|
| 30.Ne2 gxh3 | out | out | out |
| 30.Rh5 Kxh5 | out | out | out |
| 30.Rh6 Kxh6 | out | out | out |
| 30.Rh7 Kxh7 | in | out | out |

Here “in” means that the search found a route to favorable capture
labels in the simplified game. “Out” means it did not. In the first
column the only promising continuation was 30.Rh7 Kxh7 31.Ne2.
After 31...Kg6 even 32.Nc1 looked promising. Giving Black just a few
more options at g1 changed the conclusion. At 453,235 placements with
a favorable king promotion for White, another promotion left White
with mandatory captures, all of which had known labels unfavorable to
White. This removed the candidate after 31...Kg6, ...Kh6 and ...Kg7
even with all missing probes counted in White's favor. These search
filters do not by themselves certify outcomes.

## Reproduction

Use Bash, a C++23 compiler, Cargo and zstd. Supply local giveaway and
pawnless antichess tables from the
[Lichess archive](https://tablebase.lichess.ovh/tables/antichess/).
The bitboard check also passed with the table path restricted to
[these 45 files](tables).
The broader search uses more material classes. A different set of
files can change a search result or cause the optional comparisons
to fail. No third-party tables are distributed here.

```bash
d=bench/deterministic/week/alternatives/bc6/overlap/ne7/king/h5/kg6/locked
t=$(mktemp -d)
export WDL=/absolute/path/to/antichess/tables
bash "$d/replay.sh" "$t/check"
# Optional search and byte-for-byte regeneration
bash "$d/replay.sh" "$t/search" --search
```

Set `GUIDE_LIB` to an existing `libleaf_guide.a` to skip Cargo.
The [policy](shield.zst) contains one byte per Black decision, the
zero-based index among legal UCI moves sorted lexicographically. States
are visited breadth first and deduplicated by exact board and turn.
[Mailbox](vm.cpp) uses a square list and [bitboards](vb.cpp) use a
packed key. The checkers build independently of the search code.

[times.tsv](times.tsv) records elapsed and user time and peak resident
memory from individual low-priority, single-threaded GB10 CPU runs.
The pass over both turns took 122.45 s including writing its index, with
315,210,751 capture lookups, 242,702,408 cache hits and zero misses
at the table probe. The replay script took 95.68 s including compilation with an existing
Rust library. A repeated measurement can differ with cache state,
other work and table coverage. [seeding.log](seeding.log) gives counters
and elapsed seconds for every fourth king square, then the White and
Black frontier sizes by rank. [rank.tsv](rank.tsv) includes the 51
histories above and 17 earlier king-promotion tests. Zero is unresolved.
Each runup log reports the square index, placements, marked counts by
turn, deepest wave, cumulative missing probes, cumulative rejected
king-only shortcuts when enabled, and elapsed seconds.
