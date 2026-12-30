# Which captures survive 14.Nxf7?

**White beats three of Black's five legal replies.** Both 14...Qxc1 and 14...Kxf7 remain open. The separate [bound after 14.Bxb2](../hold/) prevents a forced White win there. The present position has a different history and a different set of captures.

```
1.c4 b5 2.cxb5 d6 3.a4 Nc6 4.bxc6 Nh6 5.g4 Nxg4 6.Qc2 Nxf2
7.Qxh7 Rxh7 8.Kxf2 Rxh2 9.Rxh2 g5 10.Rh4 gxh4 11.Bh3 Bxh3
12.Nxh3 Qb8 13.Ng5 Qxb2 14.Nxf7

8  r . . . k b . .
7  p . p . p N . .
6  . . P p . . . .
5  . . . . . . . .
4  P . . . . . . p
3  . . . . . . . .
2  . q . P P K . .
1  R N B . . . . .
   a b c d e f g h
```

The quickest route to test for Black is **14...Qxc1 15.Nxd6 cxd6**. The knight capture is forced. A Black win against each of 16.Ra2, 16.Nc3 and 16.c7 would prove that 14.Nxf7 loses. A White win against this plan would leave the alternative recapture 15...exd6 and the earlier 14...Kxf7.

| Position | Verified here | Open here |
|---|---|---|
| 14.Nxf7 | White wins against ...Qxa1, ...Qxb1 and ...Qxd2 | ...Qxc1, ...Kxf7 |
| 14...Qxc1 15.Nxd6 | White wins against ...Qxb1, ...Qxd2 and ...Qxc6 | ...cxd6, ...exd6 |
| 15...cxd6 | 14 Black wins in 17 replies | Ra2, Nc3, c7 |
| 15...exd6 | 10 Black wins in 16 replies | Ra2, a5, Nc3, d3, Ke1, Kf1 |
| 14...Kxf7 15.Bxb2 forced | 8 White wins in 18 replies | 10 Black moves in [gaps](gaps) |

The [35 small trees](trees.tsv) include earlier searches from the [sibling investigation](../hold/). The [three White graphs](wins) have 169,510 states after 14...Qxa1, 97,510 after 15...Qxb1 and 124,137 after 15...Qxd2. Each verifier reads the exact moves from the initial board. None uses a table or an evaluation function. The fifth column in the graph results counts White decisions. The fourth counts distinct states in that graph. The third counts visits if the graph were expanded into a tree.

## Offline replay

From the repository root on Linux with Bash, zstd and the [week build dependencies](../../../build.sh), run

```bash
w=bench/deterministic/week
d=$w/armsprint/g5/nf7
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/bin"
bash "$w/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white" "$t/audit"
```

The script verifies both forced captures at move 15, all five legal denominators, and the exact union of checked and unresolved histories. The sign in each row is relative to the player to move. The move sets at different levels overlap in the game tree. No parent sign follows from adding these counts.

## Optional rediscovery

Use the [pilot build](../../../recovery/strike/ten-g3/pilot/) and a flat local directory with the [750 hashed files](tables.sha256) from the [Lichess antichess tables](https://tablebase.lichess.ovh/tables/antichess/), including nine six-piece files. The list covers files opened during rediscovery. It is sufficient for these three runs and may contain files that can be omitted. No table bytes are distributed here.

```bash
PILOT_CACHE=1 bash "$w/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/regenerate.sh" "$t/bin" "$t/pilot" "$TABLE_DIRECTORY" "$t/again"
bash "$d/compare.sh" "$t/pilot" "$t/again" "$t/comparison"
```

The [tree searches](search) use the same native trace as the sibling study. In [pilot.tsv](pilot.tsv), the first five fields give the suffix after 14.Nxf7, exit piece limit, slots, profile and scale. Next come the two DFPN numbers, expanded nodes, slots used, reuse count, table probes and known probes. Then come plan states, decisions and microseconds. The last five fields are completion calls, plan entries, states, decisions and microseconds. These timings exclude checkers and unsuccessful trials. Regeneration compared all four uncompressed proof files byte for byte and repeated independent verification.

## Why try a smaller table exit?

The [matched runs](comparison.tsv) used one low-priority GB10 CPU thread and the same local tables. Each pair had its own fixed slot limit and a completion budget of 900,000 calls. The three-piece and four-piece runs both allowed adverse guidance through six pieces. The exit limit determines when a favorable position can be passed to the finisher.

* After **14...Qxa1**, both settings found plans within 32.5 million slots. The four-piece exit used 11,677,439 slots but failed to finish in 900,000 calls. The three-piece exit spent 26,843,261 slots and reproduced the verified strategy in 248,359 calls. The faster planning stage alone would have selected the unfinished result.
* After **15...Qxd2**, with a three-piece exit and 30.6 million slots, profile 16 at scale 4 exhausted the search budget. Profile 13 at scale 10 used 6,392,243 slots and reproduced the verified result. This comparison changes both weights together.

Each row records suffix, piece limit and profile in the first field, then slot limit, scale, status and the pilot log. The status compares the result against the verified graph or records which budget ran out. Neither comparison estimates a general speedup. Neither failure assigns a game value.
