# Four of nine Black captures ruled out after 15...cxd6

Continue the [14.Nxf7 investigation](../) with **14...Qxc1 15.Nxd6 cxd6**. The earlier replay covers 14 of 17 White moves. The three left were 16.Ra2, 16.Nc3 and 16.c7. All three remain open. Each gives Black exactly three captures.

```
1.c4 b5 2.cxb5 d6 3.a4 Nc6 4.bxc6 Nh6 5.g4 Nxg4 6.Qc2 Nxf2
7.Qxh7 Rxh7 8.Kxf2 Rxh2 9.Rxh2 g5 10.Rh4 gxh4 11.Bh3 Bxh3
12.Nxh3 Qb8 13.Ng5 Qxb2 14.Nxf7 Qxc1 15.Nxd6 cxd6

8  r . . . k b . .
7  p . . . p . . .
6  . . P p . . . .
5  . . . . . . . .
4  P . . . . . . p
3  . . . . . . . .
2  . . . P P K . .
1  R N q . . . . .
   a b c d e f g h
```

| White | White wins against | What to test next |
|---|---|---|
| 16.Ra2 | ...Qxb1 17.Rb2 and ...Qxc6 17.Na3 | ...Qxd2 17.Nxd2. The other recapture, 17.Rxd2, loses. |
| 16.Nc3 | ...Qxa1 17.Na2 and ...Qxd2 17.Rh1 | ...Qxc3 17.dxc3 forced |
| 16.c7 | No immediate refutation verified | ...Qxc7, ...Qxb1 17.Rxb1 or ...Qxd2 17.Nxd2 |

For each of the first two moves there is just one way left for Black to try to win and just one reply for White to test. The [signed trees](trees.tsv) include the side to move's sign and expanded node count. The [four White strategies](dags) use compressed move streams.

## Black's remaining work

After 16.Ra2 Qxd2 17.Nxd2, White beats ...Rc8 and ...Kd7. Against **17...Kd7** the only legal move is **18.cxd7**. The strategy covers every Black response from there. Both checkers replay the complete graph again starting before the capture. They report 78,586 distinct states, a maximum of 90 plies and 40,658,375,329 visits if unfolded. Black can try **17...e5**, which wins against 13 of 21 moves in this screen.

After 16.Nc3 Qxc3 17.dxc3, White wins against ...Rb8, ...Rc8 and ...Bg7. Black's **17...d5** wins against 12 of 21 moves here. In both pawn pushes there are alternatives earlier in the line.

## The c-pawn and the rook

After **16.c7 Qxb1 17.Rxb1** and **16.c7 Qxd2 17.Nxd2**, White wins against 12 of 14 Black moves in each position. The same two rook moves remain, **17...Rb8 and 17...Rd8**. One tactic is transferable. Following 17...Kd8, White promotes by capturing the king. Every promotion forces ...Rxd8. For each of these two histories we replayed one continuation with every promotion type, including the promotion to king. Both verifiers accepted all ten cases. This does not give the two earlier histories the same board.

In the first move order, try **16.c7 Qxb1 17.Rxb1 Rb8 18.cxb8=N**. This promotion wins for White against 10 of 11 replies. The exception still to test is **18...a6 19.Nxa6**, where White beats ...e6, ...Bg7 and ...Bh6. The remaining six moves have no verdict here. Black can also take the pawn directly with **16...Qxc7**. Black wins against 5 of 16 White replies in the direct capture screen.

The [open histories](gaps) are local to 13 decision points. They can contain both a parent and its descendants. A partial strategy or an exhausted search never changes a result higher in the tree.

## Reproduce

Run from a Linux checkout. The first script needs the week tools and zstd. Both independent rule engines check every proof from the full opening history without table files. The script compares exact legal counts with the open list and checks that all claimed forced moves really are unique.

```bash
w=bench/deterministic/week
d=$w/armsprint/g5/nf7/cd6
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/bin"
bash "$w/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white" "$t/audit"
```

Rediscovery uses the [pilot](../../../../recovery/strike/ten-g3/pilot/) and a flat local directory containing the [575 hashed Lichess tables](tables.sha256). No tables are distributed here.

```bash
PILOT_CACHE=1 bash "$w/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/regenerate.sh" "$t/bin" "$t/pilot" "$TABLE_DIRECTORY" "$t/again"
```

The [tree search inputs and measurements](search) cover 73 selected native CPU traces. Their checked strategies also establish the [33 listed parents](parents). The first five fields of [pilot.tsv](pilot.tsv) give the history suffix from 15...cxd6, relative sign, slot budget, profile and scale. Every provisional positive table exit used a three-piece limit. The remaining fields follow the [earlier pilot log](../). These files describe the successful inputs only. Failed attempts and the two verification passes are outside the reported planning and completion times.
