# 8.Nf3 defeats both 7...Rc8 and 7...h6

White wins from each of the four positions formed by the two prefixes and the two Black moves below. This is antichess with compulsory captures, a non-royal king and stalemate winning for the player without a move.

```text
1.c4 b5 2.cxb5 d6 3.Qa4 Na6 4.Qxa6 Bxa6 5.bxa6 Qb8 6.b3 Qxb3 7.axb3
1.c4 b5 2.cxb5 d6 3.Qa4 Ba6 4.Qxa6 Nxa6 5.bxa6 Qb8 6.b3 Qxb3 7.axb3

8  r . . . k b n r
7  p . p . p p p p
6  P . . p . . . .
5  . . . . . . . .
4  . . . . . . . .
3  . P . . . . . .
2  . . . P P P P P
1  R N B . K B N R
   a b c d e f g h
Black to move
```

Together with the [first twelve refutations](../../a6/), this gives White verified strategies against **14 of 18** legal Black choices. Four remain here, 7...c5, ...Kd7, ...Kd8 and ...f6. All four would have to fail for White to rule out 6...Qxb3 in this line. Neither 3.Qa4 nor 1.c4 is settled.

| Move | White strategy | Distinct states | White decisions | Longest continuation in plies |
|---|---|---:|---:|---:|
| 7...Rc8 | [8.Nf3](strategy.zst) | 10,234,433 | 6,374,390 | 230 |
| 7...h6 | [8.Nf3](h6/strategy.zst) | 47,367 | 21,512 | 40 |

## How the last two gaps closed

The [96-input strategy](../) had two gaps after 17.Kxf2. Against either 17...Ra8 or 17...Re8, White can play **18.Nc3**. If Black returns the rook to c8, both lines reach the same board. We explored the continuation once and included the common strategies under both full prefixes. The [Ra8](a.verify) and [Re8](e.verify) strategies used 87 and 68 inputs respectively, with 39 in common. Their union needed only 116 source strategies. Replaying every complete history checks whether a move order introduces a repetition or clock problem.

One shared path runs 18...Rc8 19.Ne4 Rf7 20.exf7 Re8 21.fxe8=K Bg7 22.Kxe7 Bb2 23.Bxb2. The endgame has two White kings. The direct search stopped without a winning strategy. Splitting the remaining Black pawn moves and enumerating White responses separately exposed winning moves for both 23...c6 and 23...h5. A failed search had not established a draw.

Against **7...h6**, the first split after 8.Nf3 handled 16 of 17 replies. Testing the last reply separately produced 8...f6 9.Bb2 and allowed assembly of [all 17 inputs](h6/manifest).

## Verify from the repository root

Linux with Bash, GNU tools, C++23, SQLite and zstd development packages and the zstd CLI suffices. No live tables or search cluster are required.

```bash
w=bench/deterministic/week
d=$w/routes/shallow/rc8/complete
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$d/replay.sh" "$t/white" "$t/rc8"
bash "$d/h6/replay.sh" "$t/white" "$t/h6"
```

The scripts decode the streams, compare digests, verify the first move and run the independent array and bitboard checkers on both histories. A fresh [Rc8 replay](replay251.time) took 128.91 seconds on another shared GB10 including compilation.

## Does assembly order matter?

The [251-entry manifest](manifest) combines the previous 96 inputs with the 155 rook-line entries. The [116 source measurements](inputs) use the [previous schema](../). The original source key for one reused 19.Nc3 position differs from the destination after 18.Nc3 Rf7 19.exf7 h5. Both move orders passed replay. The final parent is checked directly. Partial manifests alone cannot establish results.

| Method | Final merge time | Peak RSS in KiB | States | White decisions |
|---|---:|---:|---:|---:|
| [All 251 streams](join.time) | 30.86 s | 422,528 | 10,234,433 | 6,374,390 |
| [96 streams plus two assembled children](alternate/time) | 20.20 s | 419,904 | 10,235,162 | 6,374,871 |

The second timing excludes building the two child streams. The merger picks local moves by continuation height. Preassembly can discard choices which would be useful when strategies meet. Both versions passed replay under both histories. The first uses 729 fewer states. This comparison makes no claim of minimality.

To rebuild the second version, continue in the same temporary directory.

```bash
bash "$d/../replay.sh" "$t/white" "$t/checked"
bash "$d/../extend.sh" "$t/white" "$t/checked" "$t/extended"
bash "$d/alternate/rebuild.sh" "$t/white" "$t/checked" "$t/extended" "$t/alternate"
```
