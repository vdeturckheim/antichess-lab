# Pawnless antichess atlas 1

[Download the tables](https://github.com/vdeturckheim/antichess-lab/releases/tag/atlas-v1).
The [three-piece census](pawnless-3.csv) covers all 75 pawnless two-against-one
classes up to color exchange. The [four-piece sample](pawnless-4-sample.csv)
covers six two-against-two classes selected to explore bishop endings.
Neither set filters for reachability from the starting position. We count
each placement and side to move once with the listed colors. Captured
subsets appear in the files but are excluded from the census.

| Set | Positions | Longest decisive result |
|---|---:|---:|
| Three pieces | 31,248,000 | 47 plies in BBvK |
| Four-piece sample | 83,869,632 | 52 plies in BBvKK |

Wins and losses refer to the side to move. A player wins by losing all
their pieces or having no legal move. Captures are mandatory. Kings are
ordinary pieces. Distance counts plies to termination when the winner
minimizes and the loser maximizes time. Draws have no distance. We solve
the finite board graph with infinite play drawn, starting without history.
There is no clock in the graph. Every decisive position in this release
terminates in fewer than 100 plies under optimal play.

## Try an endgame

White has bishops on c2 and f2. Black has a non-royal king on d7.
With Black to move, White can force a win in 47 plies against the longest
defense. Black can start with d7c6. A probe prints one optimal line in UCI
coordinates. The line illustrates the result. The exhaustive successor
checks establish the result against all defenses.

From the repository root with a C++23 compiler, CMake and GitHub CLI installed,
run the following commands. Only regeneration needs CUDA.

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build -j
gh release download atlas-v1 -R vdeturckheim/antichess-lab -D build -p '*.tar.gz'
(cd build && shasum -a 256 -c ../data/SHA256SUMS)
tar -C build -xzf build/pawnless-3.tar.gz
tar -C build -xzf build/pawnless-4-sample.tar.gz
echo '8/3k4/8/8/8/8/2B2B2/8 b - - 0 1' | build/antichess probe build/atlas
echo '8/8/1B6/8/k7/8/8/1B5k w - - 0 1' | build/antichess probe build/four
```

Supply one FEN per line, no castling rights or en passant, and a fresh
halfmove clock. Color reversal is automatic. Use the three-piece directory
for one-against-one endings too. Draws return an empty line and null distance.
Probing is separate from the opening proof search.

## Bishop square colors

Among BBvK placements with both bishops on the same square color, every
decisive result takes at most six plies. Opposite-colored bishops yield
64 placements with the king to move that take 47 plies. The counts include
rotations and reflections. [See the full split](bishop-colors.csv).

```sh
c++ -std=c++20 tests/bishop-colors.cpp -o build/colors
build/colors < build/atlas/BBvK.i16 | diff - data/bishop-colors.csv
```

## Rebuild and validate

Use the CUDA build in the [main README](../README.md#build-and-reproduce)
with OpenMP enabled. Each material class is generated independently on CPU
and GPU, compared byte for byte, then checked with a separate square-array
move generator and successor encoder. A win requires a losing child at
minimum distance. A loss requires all children to win and uses their maximum
distance. A nonterminal draw requires a drawing child and no losing child.
The checker shares the input layout decoder with the generator. The optional
python-chess tests replay the longest examples and their color reversals.

```sh
export OMP_NUM_THREADS=20
build/retrograde atlas build/regenerated-3
build/retrograde atlas build/regenerated-4 BBvKK BBvRK BKvRK BBvBK BBvRR BBvBB
diff -qr build/atlas build/regenerated-3
diff -qr build/four build/regenerated-4
.venv/bin/python tests/atlas.py build/antichess build/atlas
.venv/bin/python tests/atlas.py build/antichess build/four
```

## File format

Each material file holds signed little-endian 16-bit integers. Positive
means win, negative means loss, and the absolute value minus one gives
plies. Zero means draw on valid slots. Invalid slots also contain zero.
Slots alternate White and Black pieces starting with White, each color
ordered by N, B, R, Q, K. For BBvRK the slots are B, r, B, k.
Squares run from a1 = 0 to h8 = 63. A missing piece is 64.
Identical pieces must be sorted by increasing square, with absences last.
Overlaps and empty boards are invalid.

The zero-based entry index is
`turn + 2 * (s0 + 65 * (s1 + 65 * (s2 + 65 * s3)))` with turn 0
for White and 1 for Black. Omit the s3 term for three pieces.
