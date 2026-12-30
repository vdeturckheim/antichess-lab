# Four rook offers before the e-pawns lock

After 28.Rxh3 Kg6, moving the rook first gives Black an immediate
capture. Compare this board to the [29.e4 line](../locked/README.md).
The king on b8 came from the earlier pawn promotion. Neither king
has royal status.

```text
8   . K . . . . . .
7   . . . . . . . .
6   . . . . . . k .
5   . . . . p . p .
4   . N . . . . . .
3   . . . . P . . R
2   . . . . . . . .
1   . . . . . . N .
    a b c d e f g h   White to play

1K6/8/6k1/4p1p1/1N6/4P2R/8/6N1 w - - 1 29
```

**These are search suggestions.** A position passes when White can
force a favorable label or an unavailable probe in the restricted
promotion model. A pass may disappear with more complete table files
or stronger defenses. Nothing in this directory certifies an opening
result.

## The first screen

The engine kept one candidate on each of the four boards. In every
case [30.e4](upper-roots) dropped out immediately.

| Entry after the rook offer | Only move retained | Follow-up candidates |
|---|---|---|
| 29.Rh4 gxh4 | 30.Nh3 | 31.Kc7 except against ...Kg5, where 31.Nxg5 |
| 29.Rh5 Kxh5 | 30.Ne2 | 31.Nc1 survived every reply |
| 29.Rh6 Kxh6 | 30.Kc7 | 31.Kd6 after ...g4, otherwise 31.Ne2 |
| 29.Rh7 Kxh7 | 30.Kc7 | 31.Kd6 after ...g4, otherwise 31.Ne2 |

[Full histories](high29), [move 30 candidates](mixed) and the
[28 replies](recs.1) allow targeted follow-up. [round.1](round.1)
records all the move 31 candidates. Each `root` row gives a binary
screening result. Subsequent rows contain a history and the model's
selection code, followed in some cases by the successor's local rank.

## Recheck after adding tables

Adding [eight WDL files](added) changed the [result](expanded).
The 29.Rh5 route dropped out and three offers survived. For example,
the mixed layer recorded 2,986,970 missing probes in the first run
and 259,397 in the second. Repeated positions count each time they
require a fresh probe. The logs record [unavailable files at first](missing)
and [remaining misses in the follow-up](expanded-missing). Some probes
only become necessary after adding another file.

An optimistic pass at 30.Kc7 can still encounter a promotion that
was omitted in the screen. We therefore traced **all** the legal
Black moves after choosing a candidate and rejected incomplete
strategies. Two lines illustrate the difference.

* **29.Rh6 Kxh6 30.Kc7** reached favorable six-piece exits against
  five Black replies in the trial. After **30...Kh5**, both surviving
  White choices still had gaps. The [trace counts](h6.tsv) distinguish
  unresolved moves and missing table probes. This remains open.
* **29.Rh7 Kxh7 30.Kc7** reached favorable six-piece exits against
  all seven replies. For instance, **30...Kg7 31.Kd7** avoided the
  gaps encountered after 31.Ne2. The [independently replayed paths](../rh7/)
  verify the policy under the stated WDL assumption.

The [second screen](expanded-replies) retains all move 31 candidates,
including those with unresolved continuations. A local rank helps
prioritize moves within one layer. Ranks can reset after pawn moves.

## Building the layers

The white and black e-pawns start on e3 and e5. Until the first
capture, only two further e-file arrangements are possible. White may
play e4 and leave both pawns blocked on e4 and e5, or Black may play
...e4 to lock them on e3 and e4. A pawn cannot push through a blocker.
A pawn capture immediately leaves the seven-man class.

We solve those two locked settings first. We then add each legal
e-pawn push to the quiet-move calculation for the original e3 and e5
setting. A separate layer for each black pawn square handles g2, h2,
g3, h3, g4, h4 and g5. As the pawn advances, the engine can already
look up its destination layer. A non-capturing promotion to king
connects to the two-black-king array. For g1, an extra test also
considers other promotions that leave White only compulsory captures
with known unfavorable replies. For h1 the screen only considers king
as a quiet promotion. It includes all legal promotion choices when
the pawn captures.

There are 194,130,060 placements per e-file setting in the
two-black-king array. Each of the seven pre-promotion layers adds
6,262,260 placements per setting. The combined space covers
713,897,640 placements and two sides to move, including the
[previously computed](../locked/) settings. Many cannot be reached
from the four entries above. They are useful for other roots within
these same material classes.

## Running the experiment

The Bash script applies small unified diffs to private copies of
[the reference sources](../locked/), compiles the variants and
constructs the arrays. It needs GNU patch, coreutils, Cargo, a C++23
compiler, at least 3 GB of scratch space plus build artifacts, and
absolute paths in `WDL` to a local set of
[antichess tables](https://tablebase.lichess.ovh/tables/antichess/).
The comparisons depend on the set of available tables.

```bash
d=bench/deterministic/week/alternatives/bc6/overlap/ne7/king/h5/kg6/rook29
t=$(mktemp -d)
export WDL=/absolute/path/to/antichess/tables
bash "$d/reproduce.sh" "$t/check"
bash "$d/recover.sh" "$t/check" "$t/recovered"
```

Set `GUIDE_LIB` to reuse an existing `libleaf_guide.a`. A completed
run's absolute output directory can be reused as `LAYER_CACHE`.
This regenerates the two higher pawn layers on the locked e4 and e5
board before querying the remaining arrays. The cached recipe was
tested after building the arrays individually. The early mixed-board
reporter could not interpret e3 to e4 transitions. The final reader
selects the correct locked destination, and the regenerated sources
and query output were checked against the fixed experiment.

The first script compares the retained roots to either published
snapshot. Different table sets can alter the results. The second script
uses the [seven chosen continuations](../rh7/branches), follows the
lowest admissible local rank at each White choice and checks every
Black reply. It requires the cached arrays and enough WDL files for
the chosen policy. It compares both the 341 first-visit paths and the
881 full histories byte for byte with the conditional replay package.
Run [the replay](../rh7/README.md) separately for two-engine validation.
The replay requires only 14 files and no retrograde arrays.

[times.tsv](times.tsv) contains single-thread timings on a GB10 CPU.
The two large builds overlapped. The elapsed times include waiting
for the lower table during construction of the mixed array.
