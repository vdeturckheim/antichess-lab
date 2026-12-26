# When can a lone bishop rule out an antichess win?

**Result.** Black has exactly one unit, a bishop on a dark square. White has at least one light-squared bishop. Let S be a set of files in which White pawns are allowed to stand. Pawns need not be present on every file of S. Multiple pawns on the same file are allowed.

For **at most seven White units**, White has no forced win in any such position if and only if

* S omits both b and g, and
* S omits at least one of f and h.

This is a statement about a whole family of positions, on either turn. Outside the condition, the family admits at least one White win. It does not follow that every member is winning. Positions are evaluated under antichess movement and terminal rules, without requiring a history from the initial array. If White has **no pawns**, the no-win result holds through **16 White units**. The seven-unit bound in the general statement is sharp.

We found these bounds while trying to avoid repeatedly searching a [Swiss opening variation](BA6.md). This is a computational proof. No priority claim.

## Why a geometric test suffices

Black's bishop cannot capture a light-squared bishop. Capturing Black's last piece would win for Black. Thus a White win requires a White stalemate while both bishops are present. The material bounds persist until then. White pawns keep their files until they promote, since a pawn capture would end the game. All promotion choices are allowed. Automated draw rules or repetitions cannot give White another route to victory.

At White stalemate every adjacent diagonal square of a fixed light bishop must be occupied by a White piece. An empty neighbor gives a quiet move, and an enemy neighbor gives a capture. A compulsory capture elsewhere would itself contradict stalemate. Apply this reasoning to every White piece needed as a blocker.

| Occupant | Necessary White blockers |
|---|---|
| Bishop | Every adjacent diagonal |
| Rook | Every adjacent orthogonal |
| Knight | Every on-board jump destination |
| King or queen | At least the rook requirements |
| Pawn | Its forward step must be blocked, either by a White unit or the lone dark bishop |

The test deliberately ignores pawn captures and the extra directions available to a king or queen. This enlarges the candidate set and preserves every real stalemate. Pawns on the first and eighth ranks are excluded. A pawn on its starting rank cannot jump a blocked first square.

## Exhaustion

The function `visit` in [lock.cpp](lock.cpp) tracks assigned White squares, required White squares and the dark bishop's square if a pawn has forced its location. It begins at each of 32 possible light-bishop squares. At the first missing blocker it tries each permitted occupant type above, taking the union of their requirements with the existing ones. For a pawn it also tries the Black blocker if consistent with the square color and the existing Black location. Encountering a square required to have both colors, or requiring more than the permitted material, ends that branch.

Every recursive step adds a new assigned White square. If a real stalemate exists, following its actual blockers reaches an empty set of outstanding requirements within the material bound. Additional pieces outside this closure cannot invalidate this necessity. Consequently zero candidate closures excludes stalemate. A nonzero count alone does not prove a stalemate.

For seven White units the program visits 379,056 partial configurations over all 256 allowed-file masks. It checks that zero closures occurs precisely on the 48 specified masks. There are four unconstrained files a, c, d, e, and three possible subsets of f, h. For no pawns and 16 units it visits 122,822 configurations with zero candidates. These numbers count recursive visits, including repeats.

## Witnesses for the converse and the cutoff

The separate array move generator checks the material, square colors, pawn files and zero legal moves of each example. White to move wins immediately by stalemate.

| Required pawn files | White units | FEN |
|---|---:|---|
| b | 2 | `Bb6/1P6/8/8/8/8/8/8 w - - 0 1` |
| g | 2 | `8/8/8/8/8/6b1/6P1/7B w - - 0 1` |
| f and h | 4 | `5bBR/5P1P/8/8/8/8/8/8 w - - 0 1` |
| a, c and d | 8 | `B1Bb4/PBRP4/P1P5/8/8/8/8/8 w - - 0 1` |

The first three witnesses cover all masks failing the condition. The last obeys it, but uses eight White pieces. Here the rook on c7 blocks the c6 pawn and is itself surrounded by White units on b7, c8, d7 and c6. Meanwhile the bishops on a8, b7 and c8 are diagonally enclosed. Black's bishop on d8 blocks the d7 pawn.

Reflecting files reverses bishop colors and gives the corresponding exclusion when the lone Black bishop is light. In that case b and g are still forbidden, and the forbidden pair becomes a and c.

## Reproduce

No tablebase, search index or certificate archive is required. Use a C++23 compiler from the repository root.

```bash
mkdir -p build/knight
c++ -std=c++23 -O3 bench/knight/lock.cpp -o build/knight/lock
build/knight/lock
```

The [opening replay](BA6.md#replay) combines two specific file sets with explicit nonterminal search prefixes. It verifies the ordinary finite Black-winning branches separately from the one-sided bounds.
