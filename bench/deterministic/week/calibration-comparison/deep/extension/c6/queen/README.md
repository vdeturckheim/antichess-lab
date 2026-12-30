# Three pawn defenses have the same difficult rook move

After the [9.b4 screen](../), three of the five unresolved Black replies admit a common White plan. Against **9...f6**, **9...g5** and **9...g6** we tried **10.b5 Nxb5 11.Ba3 Nxa3 12.Qa4**. Both knight captures are mandatory in all three histories. The positions differ by a pawn. Each proof begins at the initial position.

| Black's move | White wins against replies to 12.Qa4 | Open at move 12 | White wins against replies to 12...Nc2 13.Kxc2 | Open at move 13 |
|---|---:|---|---:|---|
| 9...f6 | 20 of 21 | Nc2 | 15 of 17 | Rb8, Rd8 |
| 9...g5 | 22 of 23 | Nc2 | 18 of 19 | Rd8 |
| 9...g6 | 21 of 23 | Nb5, Nc2 | 17 of 19 | Rb8, Rd8 |

These are counts of immediate legal answers covered by verified strategies. The two columns describe nested decisions. All three defenses remain unresolved, as do 9.b4 and 1.c4. The first [screen](../) also left 9...Ne6 and 9...Rd8 open.

## The rook on c8 can be offered the king

The following diagram shows the 9...g5 line after 12...Nc2 13.Kxc2. Black is to move.

```text
8  r . . . k b n r
7  p . . p p p . p
6  . . . . . . . .
5  . . . . . . p .
4  Q . . . . . . .
3  . . . . . . . .
2  P . K . P P P P
1  R . . . . B N R
   a b c d e f g h
```

**13...Rc8 loses to 14.Qxd7** under all three pawn choices. Black has two legal captures, 14...Rxc2 taking the non-royal king and 14...Kxd7 taking the queen. The full White strategies cover both captures. They use 1,585 nodes after ...f6, 17,655 after ...g5 and 9,737 after ...g6.

**13...Rd8** is the remaining defense on the ...g5 line. It changes the two captures after 14.Qxd7 to 14...Rxd7 and 14...Kxd7. A 37.6 million slot search selected 14.Qxd7 and left one continuation open under each. The final six [trials](search.tsv) followed these branches further, retaining 65 additional verified subtrees. Both paths still have gaps.

* 14...Rxd7 15.Kd2 Rxd2 16.Rb1 Rxe2 17.Nxe2
* 14...Kxd7 15.f4 gxf4 16.e3 fxe3 17.Ba6

The other legal White move after 13...Rd8 is 14.Qxa7. A winning strategy for either White move at [this exact history](open) would suffice to prove that 9...g5 loses. In the archive it is the sole key ending in `g7g5b4b5c7b5c1a3b5a3d1a4a3c2d2c2a8d8`.

## Replay, reproduce and extend

Use the same Linux [week build](../../../../../) and tools as the [parent screen](../). The checkers and the cold experiments here require no tablebase files.

```bash
d=bench/deterministic/week/calibration-comparison/deep/extension/c6/queen
t=$(mktemp -d)
bash "$d/replay.sh" "$week_bin" "$t/offline"
bash "$d/search.sh" "$week_bin" "$t/fresh"
```

The [archive](wins.zst) contains 183 full-history compact JSON trees. `assemble.sh` reconstructs eight further parents using the legal move generator. The array and bitboard verifiers then replay all 191 [results](sign.tsv). Each row reports the key, sign for the player to move and node count. The independent passes took 0.10 s at 7,680 KiB and 0.26 s at 10,240 KiB respectively. The 113 immediate White wins in the table above sum to 137,388 tree nodes. The negative test removes the 14...Rxc2 subtree after ...g5 and checks that 13...Rc8 becomes unresolved. The 113 strategies are exported to `$t/offline/replay/selected`.

The 21 recorded cold trials supply the archive in order. They expanded 202,671,417 nodes with summed per-process wall time 65.26 seconds and peak RSS of 1,093,120 KiB on a shared GB10. This describes the selected searches. Other exploratory runs are excluded. Search uses shared DFPN with scale 4. [Raw counts](search.tsv) include profile, extraction height, budget and measured time for each run. Reproduction checks deterministic fields and the exact trees.

To try new solutions, provide additional full-history compact trees as key, tab and JSON. Use the [open list](open) or descendants of those keys. The assembler accepts all legal moves, including alternate White plans. Both verifiers check the resulting claims. `closed` contains any proven ninth-move pawn defenses, with a sign of 1 for a White win and -1 for a Black win.

```bash
cat "$t/offline/trees" extra.tsv >"$t/more.tsv"
bash "$d/assemble.sh" "$week_bin" "$t/more.tsv" "$t/extended"
cat "$t/extended/counts" "$t/extended/open"
cut -f1 "$t/extended/closed"
```
