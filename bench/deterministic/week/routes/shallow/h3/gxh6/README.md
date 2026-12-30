# After 9...Kd7 10.Rxh6, the pawn capture loses

**White wins after 10...gxh6 with 11.cxd7.** Black has two legal captures on move ten. That leaves **10...Kxc6** as the only move that could still win for Black. Its outcome is unknown. The [earlier result](../ng8/) eliminated every alternative to 9...Kd7 in this particular plan.

```text
1.c4 b5 2.cxb5 d6 3.Qa4 Nc6 4.bxc6 Nh6 5.Qxa7 Rxa7
6.h3 Bxh3 7.Rxh3 Rxa2 8.Rxa2    or    6.h3 Rxa2 7.Rxa2 Bxh3 8.Rxh3
8...Qa8 9.Rxa8 Kd7 10.Rxh6

After 10.Rxh6             After 10...gxh6           After 11.cxd7

8  R . . . . b . r        8  R . . . . b . r        8  R . . . . b . r
7  . . p k p p p p        7  . . p k p p . p        7  . . p P p p . p
6  . . P p . . . R        6  . . P p . . . p        6  . . . p . . . p
5  . . . . . . . .        5  . . . . . . . .        5  . . . . . . . .
4  . . . . . . . .        4  . . . . . . . .        4  . . . . . . . .
3  . . . . . . . .        3  . . . . . . . .        3  . . . . . . . .
2  . P . P P P P .        2  . P . P P P P .        2  . P . P P P P .
1  . N B . K B N .        1  . N B . K B N .        1  . N B . K B N .
   a b c d e f g h           a b c d e f g h           a b c d e f g h
```

In antichess White can take the king and play continues. The [strategy](win.zst) covers all ten subsequent replies by Black, including d5, h5, c6, c5, e6, e5, f6, f5, Bg7 and Rg8. Two rule implementations checked **11,672,674 distinct states, 7,153,634 White decisions and a maximum depth of 220 plies** in each [full history](results). Both histories share the same strategy.

## Why search below the rook exchange?

We can pay for a difficult ending once if multiple Black moves lead to it. These two lines share a position after the last pawn capture.

```text
11...f6  12.Rxf8 Rxf8 13.d8=K Rxd8 14.e4 f5 15.exf5
11...Rg8 12.Rxf8 Rxf8 13.d8=K Rxd8 14.e4 f5 15.exf5
```

The pawn moves from f6 in one case and f7 in the other. The ending can converge again with 15...e5 16.fxe6 en passant or 15...e6 16.fxe6. We supplied these [paths](paths) when joining the components. The independent checks regenerate legal moves using the actual history, including promotions and en passant. The king promotion is a strategy choice. Other promotions have no verdict here.

## Search and replay

The [CUDA batches](batches.tsv) include neighboring lines tried in the same requests. Each row in the compressed [trace](trace.zst) gives stage, history, proof and disproof numbers, expansions, sign for the mover and slot budget. Zero means unknown. We retained [26 trees](short) for this assembly and [25 larger strategies](parts) from four-piece pilot searches. The [log](completion.tsv) covers only successful components. These used 477,269,003 pilot expansions in total. The 42,066,028 states across those components include substantial overlap. [Joining](join.time) took 85.27 seconds on a shared Linux GB10. Discovery used endgame tables. Replay needs only the repository and native tools.

The compressed strategy is the complete certificate. [Replay](replay.sh) decodes it, checks the chosen first move, runs two independent verifiers on both histories and checks the small trees separately. The large components are recorded as signatures for provenance. Only their merged strategy is distributed. The [48.90 s replay](replay.time) includes compilation of the decoder. Timing files list elapsed and user seconds, peak KiB and exit status. These measurements exclude failed searches and do not estimate time to solve the opening.

From the repository root on Linux with Bash, C++23, SQLite development files and zstd, run

```bash
w=bench/deterministic/week
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$w/bridge/forward/build.sh" "$t/forward"
mkdir "$t/fast"
ln -s "$t/white/join" "$t/white/verify" "$t/forward/verifybits" "$t/fast/"
bash "$w/routes/shallow/h3/gxh6/replay.sh" "$t/week" "$t/fast" "$t/proof"
```
