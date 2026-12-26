# One winning move out of 31

**White to play.** The same diagram follows either 8.c3 or 8.c4. After 8.c4 the black pawn must capture en passant.

> 1.g3 c5 2.Nh3 g5 3.Nxg5 Bg7 4.Nxh7 Bxb2 5.Bxb2 Rxh7 6.Bd4 Rxh2 7.Rxh2 cxd4 8.c4 dxc3 9.Nxc3 e5

`rnbqk1n1/pp1p1p2/8/4p3/8/2N3P1/P2PPP1R/R2QKB2 w - e6 0 10`

<details>
<summary>Show the solution</summary>

**10.Rh6!** forces the knight out. Every Black reply in this continuation is compulsory.

> 10...Nxh6 11.g4 Nxg4 12.f4 exf4 13.Kf2 Nxf2 14.Nb1 Nxd1 15.e4 fxe3 16.dxe3 Nxe3 17.a4 Nxf1 18.Nd2 Nxd2 19.Rb1 Nxb1 20.a5 Qxa5

White has no pieces. This line uses en passant again on move 15. On move 16 White must take the pawn back, so avoiding recaptures is only a heuristic.

</details>

## What is proved

* [White strategy](win.json) with exactly one legal Black reply at every turn. This specifies one winning continuation.
* [30 Black strategies](refutations.tar.gz), one per [other legal move](index.tsv), with 4,520 expanded nodes combined. These prove every alternative loses, ruling out even drawing alternatives.
* Two separate bounded searches give a minimum expanded tree of **23 nodes**. [Per-move bitboard bounds](root.csv) give zero for no solution within the budget. [Square-array search](min.txt) counts four minimum strategies in the relaxed model of the [minimum study](../../minimum/README.md). [One minimum witness](min.json) passes strict replay. First-move uniqueness allows multiple winning continuations.

From the repository root run `bash bench/fourpaths/puzzle/replay.sh`. It builds the independent C++23 verifier, regenerates both routes, checks all legal first moves against the certificate index and replays both sides through terminal positions. The following reproduces the minimum searches separately.

```sh
d=build/frontier
mkdir -p "$d"
fen=$(cut -f2 bench/fourpaths/puzzle/root.tsv)
for t in tree check;do
  c++ -O3 -std=c++23 bench/minimum/$t.cpp -o "$d/min-$t"
  "$d/min-$t" 23 <<<"$fen"
done
```

This is a reachable tactical position. It does not settle 1.g3 or establish historical priority.
