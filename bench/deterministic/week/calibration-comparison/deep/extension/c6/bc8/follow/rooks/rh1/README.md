# 29.a4 Rxa4 30.Rh1 in the Kc3 rook line

This follows the [second rook recapture](../../rh4/rooks) in **1.c4 c6**, with **27...Rg8 28.Rg4 Rxg4 29.a4 Rxa4 30.Rh1**. The other sixteen White moves after 29...Rxa4 have [checked Black wins](../). The sibling [29.Kc2 Ng5](../re4/) has also been settled in Black's favour.

```text
After 30.Rh1                 After 30...Rh4 31.Rxh4 Ng5

8  . . k . . . . .           8  . . k . . . . .
7  . . . . p p . n           7  . . . . p p . .
6  . . . . . . . .           6  . . . . . . . .
5  . . . . . . . P           5  . . . . . . n P
4  r . . . . . . .           4  . . . . . . . R
3  . . K . . . p .           3  . . K . . . p .
2  . . . . . . . .           2  . . . . . . . .
1  . . . . . . . R           1  . . . . . . . .
   a b c d e f g h              a b c d e f g h
   Black to move                White to move
```

## Switching the side under test

A [finite search](screen.tsv) over all 27 Black moves found **19 White wins**. It left the rook moves Ra1, Ra6, Ra7, Ra8, Rb4, Rc4, Rd4 and Rh4. After **30...Rd4** the only legal answer is **31.Kxd4**. Five of the twelve Black alternatives to 31...Ng5 have White wins too. The two independent rule engines replayed all 24 finite trees from their exact opening histories, 324 nodes in total.

The initial attempt on 31...Ng5 used 135 million slots at a four-piece exit and expanded 107,991,557 nodes in 106.63 s without a complete strategy. Switching to a White search with a six-piece exit screened the other seven rook moves. Ra1, Rc4 and Rh4 all received negative White hints. Switching back to Black produced a proposal only for **30...Rh4**. This sacrifice forces **31.Rxh4**, then **31...Ng5** leaves 19 White choices. The Black pilot took 5.20 s to produce [4,538 paths](plan.zst) down to six pieces. All [pilot rows](pilot.tsv) use profile 14, scale 0 and pruning through six pieces. The side column gives the side being sought. Both tables use `s` for the position after 30.Rh1 and `p` after 31.Kxd4. A failed search or negative hint gives no result for either colour.

The six-piece proposal requires completion and both full-history checks. **30.Rh1 is unresolved in this checkpoint.**

## Replay and discovery

The finite certificates need no external tables. The optional search regenerates both screens and compares the tree bytes and search counts.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/replay.sh" "$t/week" "$t/replay"
bash "$w/alternatives/d5/build.sh" "$t/week/jobs" "$t/tools"
bash "$d/discover.sh" "$t/tools/split" "$t/screen"
```

For the pilot and packed completion set `WDL` to absolute, colon-separated local antichess table directories. Table availability can change the pilot paths. Omit `FRESH=1` to use the archived paths. Only a complete verified stream yields success.

```bash
p=$w/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
FRESH=1 bash "$d/guide.sh" "$t/pilot" "$t/rh4"
```
