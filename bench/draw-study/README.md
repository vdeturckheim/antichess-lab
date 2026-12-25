# Four ways to keep playing in NBQK v Q

Among 914,941,440 placements with White to move, the [five-piece census](../five/)
finds **32 draws**. Up to rotations and reflections, they are four versions of
the same study. All four converge after five plies. With Black to move on
those same boards, Black wins in two plies.

This is **unclocked antichess**. Captures take priority over all quiet moves.
Kings are ordinary capturable pieces. A player wins by losing all their pieces
or being unable to move. Endless play draws. We make no claim about novelty,
reachability from the opening or outcomes under a move clock.

## The stationary knight

Try White to move from `8/B7/1Q5K/8/8/8/8/q5N1 w - - 0 1`. The other
three starts independently shift the queen from b6 to b8 or the king from
h6 to h5, or both.

```text
8   . . . . . . . .
7   B . . . . . . .
6   . Q . . . . . K
5   . . . . . . . .
4   . . . . . . . .
3   . . . . . . . .
2   . . . . . . . .
1   q . . . . . N .
    a b c d e f g h
```

On the diagram, Black would love to play **…Qxg1**. White must
capture on g1, leaving Black empty-handed and victorious. The queen
on b6 makes the capture. With the queen on b8, the bishop on a7 does it.

White has 29 legal moves here. Only **1.Qb1!** saves the game. It blocks
the first rank between the black queen and the knight. Black must capture.
**1…Qxb1** preserves the draw and **1…Qxa7** loses. Now **2.Bb8!** removes
the bishop from the a7–g1 diagonal. Black must capture again. Taking the
knight now loses because the bishop can no longer take back. After
**2…Qxb8 3.Kg6** all four starts reach the same position.

Black has 21 legal moves here and only **3…Qb4** draws. After **4.Kh6**
Black has a choice of two safe routes.

| Black's fourth move | Continuation | Return position |
|---|---|---|
| 4…Qb8 | 5.Kg6 Qb4 6.Kh6 | Kh6 Ng1 v Qb4, Black to move |
| 4…Qa4 | 5.Kg6 Qb4 6.Kh6 | Kh6 Ng1 v Qb4, Black to move |

The knight stays on g1. Black can alternate between routes indefinitely.
Every legal deviation from the drawing moves above gives the opponent a
forced win. The certificate checks those deviations as well as both loops.

## Where all the drawn starts lead

The census counts each rotation and reflection separately. W/L is relative
to the player on move. The five distinct pieces occupy different squares.

| Turn | Win | Draw | Loss | Draw orbits |
|---|---:|---:|---:|---:|
| White | 426,076,328 | 32 | 488,865,080 | 4 |
| Black | 563,978,416 | 4,640 | 350,958,384 | 580 |

Each Black draw has precisely one saving move. It captures either White's
queen or White's bishop. Following **all** draw-preserving moves from every
representative gives 1,322 drawn states including descendants, before further
symmetry reduction. The checker groups mutually reachable states into strongly
connected components and keeps those containing a cycle. It rotates or
reflects each component as a whole, retaining the side to move. Only four
component shapes remain. Each starting orbit can reach exactly one shape.

| Turn and first saving move | BK v Q, 4 states | NBK v Q, 4 states | NK v Q, 6 states | NK v Q, 19 states |
|---|---:|---:|---:|---:|
| White Qb1 in diagram orientation | 0 | 0 | 4 | 0 |
| Black captures queen | 13 | 53 | 173 | 311 |
| Black captures bishop | 0 | 0 | 0 | 30 |

Table entries count starting orbits. A component's size counts positions
with turn, including alternative routes. The six-state family is the pair
of four-ply loops in the study. They share two states.

## Check offline

From the repository root, with Bash, gzip, awk and a C++20 compiler, run

```sh
bash bench/draw-study/test.sh
```

[verify.cpp](verify.cpp) reads the [compressed certificate](proof.txt.gz)
without the engine or a tablebase. It independently generates legal moves by
testing all origin/destination pairs. It checks 23,782 distinct positions,
all eight images of each root for uniqueness, the four reversed-turn wins,
the study routes and the component classification. The script also tests
six corrupted certificates.

Each row contains a FEN, a signed integer and a UCI move or `-`. FEN
counters are placeholders. The integer encodes a result and a decreasing
bound, with the sign from the side to move.

* A terminal has rank +1 for a win and −1 for a loss.
* A positive nonterminal must supply a legal move to a negative rank of
  smaller absolute value. A negative rank requires every legal reply to
  have a smaller positive magnitude. These obligations force termination
  within the absolute rank minus one plies. They allow nonoptimal distances.
* A zero rank requires every legal successor to have nonnegative rank
  and at least one to have rank zero. Either player can therefore stay
  inside the draw graph or win if the opponent leaves it. This establishes
  both non-loss strategies, even on cycles.

The certificate proves the listed draws and their mechanisms. **Exhaustiveness
depends on the census**. Ruling out additional draws and verifying the full
W/L counts requires regenerating the table. On a suitable CUDA host, follow
the [five-piece build requirements](../five/) and run

```sh
bash bench/five/build.sh five graph
FIVE_MASK=1 build/five/graph NBQKvQ build/five/NBQKvQ.i16
bash bench/draw-study/test.sh build/five/NBQKvQ.i16
```

The optional table argument runs [generate.cpp](generate.cpp), which scans
full-material zero ranks, removes diagonal duplicates, records the decisive
branches needed for verification and compares the decompressed proof byte
for byte. The original little-endian table has 785,427,500 bytes and SHA-256
`438de9ef042cb381f1eb8ee06f763c2556efcf197ec913ca3ecf0acbb68ac8c8`.
