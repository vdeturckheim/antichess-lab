# Two tempting rook sacrifices after 10.Bh3

**Both fail under the ...e5 move order.** This narrows the search under [9...g5](../) but leaves 10.Bh3, 10.Rh4 and 3.a4 open.

```
1.c4 b5 2.cxb5 d6 3.a4 Nc6 4.bxc6 Nh6 5.g4 Nxg4
6.Qc2 Nxf2 7.Qxh7 Rxh7 8.Kxf2 Rxh2 9.Rxh2 g5
10.Bh3 Bxh3 11.Rxh3 Bh6 12.Rxh6 e5
13.Rxd6 Qxd6 14.Ke3 Qxd2 15.Kxd2

Black to move
8  r . . . k . . .
7  p . p . . p . .
6  . . P . . . . .
5  . . . . p . p .
4  P . . . . . . .
3  . . . . . . . .
2  . P . K P . . .
1  R N B . . . N .
   a b c d e f g h
```

* **15...Rd8** wins for Black against 16 of 17 legal moves. The exception is **16.Nf3! Rxd2 17.Nxe5**. The complete White win from 15...Rd8 has 4,770,671 distinct states, 2,981,031 White decisions and a maximum length of 194 plies. Winning 16 siblings does nothing to repair this choice.
* **15...Kd7 16.cxd7 Re8** forces promotion. Against the ordinary queen or rook promotion, Black wins. Both **17.dxe8=N** and **17.dxe8=B** win for White. King promotion is unresolved. This rules out 16...Re8 specifically. Other Black moves after 16.cxd7 remain possible.

The same board arises via **14.Ke1 Qxd2 15.Kxd2**. We checked each of the three White policies again from that complete alternate history. Each starts at 15...Rd8, 16...Re8 or 17.dxe8=B respectively. At the bishop root Black is to move and loses, so the recorded sign is −1. The positive signs are wins for the player on move.

## Where the search can still improve

| Branch | Independently checked Black wins | Remaining moves without a Black win in this set |
|---|---:|---|
| 11...Qb8 | 28/32 | 12.Rf3, Rh4, Rh6, Rh7 |
| 11...Bh6 12.Rxh6 Rc8 13.Rxd6 Qxd6 | 17/19 | 14.Ke1, Ke3 |
| Same line with 12...e5 | 17/19 | 14.Ke1, Ke3 |
| Same line with 12...Kf8 | 16/19 | 14.Ke1, Ke3, e4 |
| 12...Rc8 with 14.Ke3 Qxd2 15.Kxd2 Rd8 | 15/17 | 16.Kd1, e3 |
| 12...Rc8 with 14.Ke3 Qxd2 15.Kxd2 e5, or 12...e5 then 15...Rc8 | 13/17 each | 16.Ra2, Ra3, e3, e4 |

After 12...Rc8 or 12...e5, 14.Ke1 and 14.Ke3 both allow ...Qxd2. Two of the three White recaptures then lose for White. The sole gap is **15.Kxd2**, identical for the two king moves within each line. Exchanging the order of ...Rc8 and ...e5 gives another chance to reuse work. The halfmove clock and en passant field differ. We tested both histories separately even where a shared strategy worked. In contrast, the two ...Rd8 attempts leave the e-pawn on different squares. The refutation above applies only to the ...e5 line.

## Offline replay

Run on Linux from the repository root with Bash, a C++23 compiler, zstd and the usual week build dependencies. No CUDA service, table files or network access are needed.

```bash
week=bench/deterministic/week
d=$week/armsprint/g5/next
t=$(mktemp -d)
bash "$week/build.sh" "$t/w"
bash "$week/recovery/pawn/nh4/build.sh" "$t/w" "$t/white"
bash "$week/bridge/forward/build.sh" "$t/fast"
WHITE_BITS="$t/fast/verifybits" bash "$d/replay.sh" "$t/w" "$t/white" "$t/replay"
```

The independent bitboard replay can also use the ordinary White verifier by omitting WHITE_BITS. The script checks all 181 stored JSON trees, regenerates legal replies at the 14 sites in [groups](groups), rebuilds the 147 covered Black roots and replays the six White cases. [uncovered](uncovered) lists the 32 entries without a Black certificate at these sites, including some listed White wins. The groups overlap. Their counts cannot be added to estimate progress on 1.c4.

## Measurements

[CPU splits](timing.tsv) are native DFPN searches with profile 13 and scale 4. [GPU scouting](scout.tsv) batched the 15th and 16th moves for both 15.Kxd2 boards with a 918,000 cap. From this shared run 31 checked siblings of the two ...Rd8 moves were retained. [White searches](white.tsv) show root budgets and the cost of completing the endgame plans at four pieces with pruning up to six, a 45 million step completion budget and reset depth 14. The full time column covers completion and both original checks, excluding initial search and reassembly. Elapsed seconds and peak KiB reflect concurrent jobs on one GB10 worker. [Other probes](probes.tsv) include exhausted budgets and candidate signs. They carry no evidentiary weight. No draw or opening verdict is inferred from them.

The last three rows in `probes.tsv` illustrate a search hazard. For 12...Rc8 and the later 17.dxe8=B, the two requested winners led to opposite provisional root numbers. Neither run produced a strategy for its target player. No result for that branch is inferred from those numbers. The two checked promotion wins above belong specifically to 12...e5.

For the White partial strategies the per-root timings in `white.tsv` refer to the searches **after** 17.Nxe5, 17.dxe8=N and 17.dxe8=B. The stored first two move streams include earlier choices to verify the parent as well. The two complete-history checks of each stream use no search guidance. `replay.time` gives elapsed seconds, user seconds, peak KiB and exit status for the offline run.
