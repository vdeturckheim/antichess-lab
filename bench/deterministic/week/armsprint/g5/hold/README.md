# Black can prevent a White win after 14.Bxb2

Follow the [9...g5 branch](../) from the initial position.

```text
1.c4 b5 2.cxb5 d6 3.a4 Nc6 4.bxc6 Nh6 5.g4 Nxg4 6.Qc2 Nxf2
7.Qxh7 Rxh7 8.Kxf2 Rxh2 9.Rxh2 g5 10.Rh4 gxh4 11.Bh3 Bxh3
12.Nxh3 Qb8 13.Ng5 Qxb2 14.Bxb2
```

**White cannot force a win from here.** Black can follow a strategy that either wins or reaches a position where White can never win. We do not decide which outcome Black can force. White can still choose **14.Nxf7** instead. The bound therefore leaves 13.Ng5 and 9...g5 open.

## Black's strategy

The common line is **14...Kd8 15.Nxf7 Kd7 16.cxd7 Bg7 17.Bxg7 Rf8 18.Bxf8 c6**. The kings can be taken. Captures are mandatory. The independent [side trees](cuts.tsv) prove Black wins against 16.Nxd6, 17.Nxd6 and 18.Nxd6. Now White has two choices.

* **19.Bxe7 c5 20.Bxd6 h3 21.Bxc5 h2 22.Bxa7 h1=B** leaves Black a single light-square bishop. Independent winning trees also cover 20.Bxh4 and 20.Nxd6.
* **19.Nxd6 exd6 20.Bxd6 c5 21.Bxc5 h3 22.Bxa7 h2** gives White a tempo. For 25 of 26 choices, 23...h1=B reaches the same material guarantee, including after every White promotion. The last move, **23.Kg1**, forces a capture. Black plays **23...hxg1=B** and White must play **24.Bxg1**, giving Black a win on the spot.

The [replay trace](endpoints.tsv) has five independently verified Black wins at cut points, one Black win with no pieces left and 26 bishop endings. Each line starts from the original game history.

## Why White cannot immobilize the army

Black has just a light-square bishop. A White dark-square bishop always survives, because Black cannot take it. If White takes the last Black piece, Black immediately wins. While the game continues, White pawns therefore cannot change files. We must also exclude a win by **White having no legal moves**.

```text
After 22...h1=B on the first line, White to move

8  . . . . . . . .
7  B . . P . N . .
6  . . . . . . . .
5  . . . . . . . .
4  P . . . . . . .
3  . . . . . . . .
2  . . . P P K . .
1  R N . . . . . b
   a b c d e f g h
```

The [checker](hold.cpp) verifies the material at each endpoint. It then rules out every possible immobilization using a single bound covering up to nine White pieces.

1. Start a dark-square bishop on each possible dark square. Every diagonal neighbor on the board needs a friendly blocker. A free neighbor permits a move and an enemy neighbor permits a capture.
2. Pick a required square. Try each available friendly blocker there and add its requirements. A knight needs all its jump destinations occupied. A rook needs its orthogonal neighbors. A king or queen needs all eight neighboring squares that lie on the board. An antichess king has no check restrictions.
3. Allow a rook, two knights, a king and four pawn slots in addition to the permanent bishop. Each pawn slot can instead supply **any** promotion, including a king. Spending an available original piece before a promotion leaves at least as many choices for other squares.
4. An unpromoted pawn must still be on its file and no farther back than a4, d2, e2 or d7, respectively. The square ahead needs a blocker. Allow the lone Black bishop there on a light square, provided it would offer no capture. The search only places pieces needed to block the growing set. This permits any subset of the other pieces and even many unreachable placements.

Any true stalemate would finish this search with no outstanding blocker requirement. Neither implementation found one. The mailbox and bitboard builds visited 32,181 and 32,394 recursive states, using different orders and formulas for the required squares. They share the material argument. This proof needs no assumption of eventual termination. A repetition or draw cannot give White a win.

## Separately verified results

The [83 signed inputs](rows.tsv) cover additional positions. The counts refer to legal moves at each listed node. The safety argument above contributes **zero** wins to this table.

| Position | Verified wins in this package | Remaining moves here |
|---|---:|---|
| 12.Nxh3 | White 12/15 | ...Qb8, ...Qd7, ...f6 |
| 12...Qb8 | Black 18/21 | 13.b3, 13.b4, 13.Ng5 |
| 13.b3 Qxb3 | Black 19/21 | 14.Ra2, 14.Ng5 |
| 13.b4 Qxb4 | Black 20/21 | 14.Ng5 |
| 13.Kg3 hxg3 | Black 15/15 | None |

The separate [12...f6 certificate](../f6/verify) brings White's combined coverage to **13/15**. This directory replays its own twelve. After ...Qb8, the 18th Black win is assembled at 13.Kg3 from all 15 continuations after ...hxg3. Both engines agree on 17,421 expanded visits. The two unresolved 14.Ng5 cases transpose if Black chooses ...Qxa4 and White plays Rxa4. That observation alone assigns no sign.

## Replay on Linux

From the repository root, use Bash, zstd, a C++23 compiler and the [week build dependencies](../../../build.sh).

```bash
week=bench/deterministic/week
d=$week/armsprint/g5/hold
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/audit"
bash "$d/test.sh" "$t/audit"
bash "$d/regenerate.sh" "$t/bin" "$t/search"
```

Use the replay wrapper as the verification entry point. It verifies the exact signed trees with both engines before passing the five Black wins to the material checker. Both builds then replay the full history, require every White option and compare their endpoint traces. The negative tests require rejection of a missing, duplicated or invalid cut. The optional final script reruns the [88 selected CPU searches](search), rebuilds the cut trees and compares the stored certificates byte for byte. Search effort on unrelated or unsuccessful lines is excluded from these measurements. No GPU or downloaded tables are needed for this replay.
