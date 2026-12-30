# A bishop can deny a forced win against a larger army

This is a sufficient condition in antichess with compulsory captures. It rules out a forced win for one designated side. The other side could have a winning alternative to the defensive strategy below. No claim of an exact draw or a solved opening depends on this test. [The separate 22...Bb2 results](../bb2/) use only conventional proofs.

## Example from a different Black try

After [22.f3](../), try 22...Kc6 23.a8=B Ne8 24.Bxc6 g6 25.Bxe8 Bb2 26.Bxf7 Be5 27.Bxg6 Bc3. The [full history](example.key) reaches this board with White to move.

```text
8  . . . . . . . .
7  . . . . . . . .
6  . . . . . . B .
5  . . . . . . . .
4  . . . . . . . .
3  . . b . . P . P
2  . . . . . . . .
1  . . . . . B N .
   a b c d e f g h
```

Black has only the dark-square bishop on c3. White can keep the bishop on g6 moving between g6 and h7 forever. Neither White bishop nor either pawn attacks a dark square. The knight on g1 attacks only light squares. Black can take the knight if it gets the chance, yet Black will never lose its bishop or run out of moves. This blocks a Black win even with the remaining pawns and knight on the board.

## Invariant and argument

Call the side trying to force a win T and the defender D. Choose a square color C. Both sides must have at least one bishop. The following conditions are sufficient, irrespective of the turn.

1. All T material is bishops and pawns on C. Every T pawn is blocked directly ahead by a D pawn. No T pawn can capture. No en passant marker is present.
2. D has only bishops and pawns on the opposite color, plus any number of knights on C.
3. Each side has a bishop with a diagonally adjacent square free of friendly pieces. For T that square may contain a D knight.

The proof uses only losing chess move rules, with no check restriction.

**Legal reversals.** D bishops and pawn captures stay off C. The stationary D knights attack only the opposite color. Thus D has no compulsory capture. D chooses one mobile bishop and an adjacent free square, then alternates those two squares whenever D moves. Both endpoints stay beyond the reach of every T piece. No other D piece moves. In particular, a knight being captured cannot open an attack on C by any remaining D piece. The exact reverse step is always legal on the next D turn.

**T always has a legal move.** The opposing pawn pairs stay fixed. A T pawn cannot start moving or gain a capture when stationary D knights disappear. The only T moves are bishop moves within C, including compulsory captures of knights. Consider the graph of squares of C, removing T pawn squares and joining adjacent diagonal squares. Each T bishop stays in its connected component. D cannot capture one, so every component keeps its count of T bishops. At least one component starts with both a T bishop and a vertex without a T bishop. This includes a spare vertex occupied by a D knight. Connectivity gives an edge from an occupied to a spare vertex. If a capture is compulsory, some bishop can capture. Otherwise that edge supplies a quiet move. This excludes stalemate even with several promoted bishops.

**No last-piece escape.** D cannot take a T piece. T cannot take the shuttling D bishop. Neither side can shed its last piece. The shuttling bishop always has a move and T always has a move. Only finitely many captures can occur. The quiet clock or repetition can end the game without giving T a win. Without such a limit, perpetual play still denies T a finite forced win.

## Test results

[The bitboard predicate](shuttle.hpp) and [independent mailbox checks](check.cpp) agreed on 3,854,144 combinations of placement, designated side and turn. They accepted 849,812. Mailbox move generation checked all 3,658,528 legal T moves from accepted T turns, including 51,331 captures. From accepted D turns it chose one legal D bishop move and checked the reverse move after every T reply, for 3,658,528 successful reversals. The test includes explicit stalemate, trapped defender, missing bishop, knight capture and en passant cases.

[Counts by class](check.tsv) include every placement in BvB, BvBN, BvBP and BBvB for the stated material orientation. BPvBP uses every opposed pawn pair on a single file with no space between them. Pawns stay off ranks one and eight. BPvBNP samples the paired positions where the sum of both bishop square numbers and the D pawn square number is divisible by 37, then tries every free knight square. Squares are numbered from a1 = 0 to h8 = 63. Each placement is tested with both assignments of T to White or Black and both turns. Orientations may describe the same position multiple times.

[The table cross-check](tables.tsv) returned a label on all 849,812 accepted inputs. No strong WDL win for T was observed. The [Rust guide](../../../../../../../cluster/leaf/guide.rs) reports ordinary draws, cursed wins and blessed losses together, so these data alone cannot certify exact draws. The proof above is independent of the labels. [Checksums](tables.sha256) identify the seven principal local table files. The six-man example after 27...Bc3 and its parent 27.Bxg6 each returned label 2 (neutral). The test prints these two labels to standard error, outside the placement counts. A missing six-man label prints 0. Dependent material classes can be needed for WDL captures. Obtain antichess tables separately, for example from [Lichess](https://tablebase.lichess.ovh/tables/antichess/).

## Reproduce on Linux

The first test needs only Bash and a C++23 compiler. The other two use a [pilot build](../README.md) with local table directories supplied in WDL.

```bash
week=bench/deterministic/week
d=$week/alternatives/bc6/pawn/kd3/shuttle
t=$(mktemp -d)
bash "$d/test.sh" >"$t/check"
cmp "$d/check.tsv" "$t/check"
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/bin"
# Set WDL to the colon-separated absolute table directories beforehand.
bash "$d/test.sh" "$t/bin" >"$t/labels"
cmp "$d/tables.tsv" "$t/labels"
bash "$d/ab.sh" "$t/bin" "$t/run" >"$t/paired"
```

## What changed in search

The [four histories](positions.tsv) exercise two direct cases and two larger ancestors. The [ABBA comparison](ab.tsv) uses the same DFPN profile 14, scale 4, 2,000,000 slots, split height 2 and three-piece table limit in both builds on one busy GB10. The experiment adds a single cutoff in a temporary copy of the pilot. Cutoffs never create a reusable result. An excluded root still returns one unresolved gap.

| Position | Unmodified expansions | With predicate | Predicate hits |
|---|---:|---:|---:|
| 27...Bc3 | 1,848,021 | 0 | 1 |
| 27.Bxg6 | 1,875,694 | 0 | 1 |
| 22...Kc6 23.a8=B | 1,863,154 | 1,828,466 | 24,765 |
| 22...Bb2 | 1,886,859 | 1,864,950 | 19,224 |

Both earlier positions still exhausted the allocation. At 22...Bb2 the modified search retained eight provisional subtrees against nine in the control. This gives a useful immediate rejection at the two direct cases. It provides no evidence of a general improvement in time to verified proof. No production solver or verifier was changed.
