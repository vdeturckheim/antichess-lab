# Opposite bishops with a promotion budget

The [seven-unit bound](../OPPOSITE.md) leaves a natural question. How does the classification change if we require each side to fit the material inventory of a real game? This experiment adds that necessary condition and finds **41 sets of allowed White pawn files where White cannot force a win at any material count up to 16**. Ignoring the promotion budget gives 24 exclusions. The extra 17 arise because all candidate stalemates there would require more promotions than the original pawns can supply.

## Setting

Black has only a dark-squared bishop. White has at least one light-squared bishop and up to 16 units total. The mask names the files where White pawns may stand. A set may contain unused files. Bit zero is a, bit seven is h.

The Black bishop can never capture the light bishop. A White capture would remove Black's last unit and win for Black. Thus the only possible White victory requires White stalemate. Until then, White pawns can advance, promote or disappear but cannot change files. A missing stalemate across the family is a one-sided exclusion, with both draws and Black wins possible in principle. The existence of a stalemate in the family alone says nothing about the outcome of a particular nonterminal position.

We charge each surviving White pawn one original pawn. We charge all surplus units against the remaining pawns, allowing one queen, one king, two rooks, two knights and one bishop of each square color as original units. The total cost must be at most eight. Captures or promotions preserve this upper bound. One variant also requires at most one surviving pawn per file, another invariant when no pawn captures are possible.

## Exact thresholds under these constraints

Use the first matching row. The entries are the minimum **total White units** permitting White stalemate in this model. Upper bounds are legal static stalemate configurations. We make no claim of reachability from the initial array.

| Allowed files include | Masks | Repeated files permitted | At most one pawn per file |
|---|---:|---:|---:|
| b or g | 192 | 2 | 2 |
| f and h | 16 | 4 | 4 |
| a, c and d | 6 | 8 | 8 |
| a, c, e and f | 1 | 12 | 13 |
| None of the preceding conditions | 41 | Impossible through 16 | Impossible through 16 |

For example, mask 53 permits only a, c, e and f. A 12-unit witness uses White pawns on a7, c7, c6, e6 and f7. Its four rooks cost two promotions and its second light bishop costs one more.

    RBRRBb2/P1PBRP2/2P1P3/8/8/8/8/8 w - - 0 1

With distinct pawn files, 13 units are necessary and sufficient in that family. A king on a8 participates in this witness.

    KBB1Bb2/RBRBRP2/P1P1P3/8/8/8/8/8 w - - 0 1

File reflection gives the corresponding test when the lone Black bishop is light. The first matching condition then checks for b or g, both a and c, all of e/f/h, or all of c/d/f/h, respectively.

## Proof method

[family.cpp](../family.cpp) searches in increasing material order. It marks a starting light bishop, then requires White occupation on every adjacent diagonal. At the lowest-index unassigned required square, it tries every necessary blocker type. Rooks require adjacent orthogonal squares, knights all jumps, bishops adjacent diagonals, and either kings or queens all adjacent squares. The immediate mobility constraints of a blocked queen and king coincide. After exhausting their original slots, a promoted king or queen can be replaced by a rook. This cannot increase pawn costs or introduce movement because every orthogonal neighbor was already blocked.

A pawn must have a blocked step and cannot attack the dark bishop. The Black blocker is unique and on a dark square. No second pawn step is possible through a blocker. Whenever the closure is complete, the code constructs a FEN and confirms zero legal moves using the independent array generator. Removing unrelated White pieces outside the required closure cannot open a move because the closure contains every required White blocker. Removal only reduces material costs. A smaller file mask's witness is valid for a larger mask and is transferred only after lower material counts were excluded.

[stock-check.cpp](../stock-check.cpp) tests the claimed threshold rules separately. It starts at the highest-index missing square, recomputes promotion cost from counts and allows even promoted queens and kings. In the absence of a fixed Black blocker it does not require an available location, an overapproximation safe for exclusions. At each lower bound it suffices to reject maximal allowed file masks, since removing allowed files cannot create a new stalemate. Both variants pass 16 maximal exclusion tests each.

The checker replays every positive witness and checks the bishop colors, material, pawn files and lack of legal moves. As a further necessary test, it assigns surviving pawns and required promotions to distinct original pawn files. For a surviving pawn the minimum file displacement cannot exceed its rank gain. A promoted bishop must have had the correct square color at promotion. The minimum total capture requirement cannot exceed 15. Every witness passes, so these additional trajectory bounds preserve the thresholds. The assignment test does not construct a move history.

| Case | Main search visits | Lower-bound checker visits | Witness checks |
|---|---:|---:|---:|
| [Repeated files](stock.csv) | 250,405,613 | 48,129,138 | 215 |
| [Distinct files](distinct.csv) | 177,838,851 | 39,037,180 | 215 |

Visits count recursive calls. Witness checks include reused positions for file supersets. The columns in each CSV identify the allowed mask, minimum material, actual pawn-file mask, direct search visits for that mask and witness FEN. The marker `>16` means exclusion for every allowed material count.

## Reproduce

From the repository root, with a C++23 compiler and no external database, run

```bash
d=build/knight
s=bench/knight
mkdir -p "$d"
c++ -std=c++23 -O3 "$s/family.cpp" -o "$d/family"
c++ -std=c++23 -O3 "$s/stock-check.cpp" -o "$d/stock-check"
"$d/family" --inventory >"$d/stock.csv"
"$d/family" --distinct >"$d/distinct.csv"
cmp "$s/material/stock.csv" "$d/stock.csv"
cmp "$s/material/distinct.csv" "$d/distinct.csv"
"$d/stock-check" <"$d/stock.csv"
"$d/stock-check" --distinct <"$d/distinct.csv"
```

Running the main enumerator without flags removes the promotion stock condition while retaining at most eight White pawns. This control produces 232 positive masks, including 17 at 16 White units.
