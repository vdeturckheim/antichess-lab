# Testing 6.Qxc7 and the proposed 8...g5 defence

**2.Qb3 is open.** One branch of the [earlier Black proposal](../../forcing/qb3/deeper/)
has been refuted. In a second branch we found a much narrower list of
conditional targets. These two results apply to different White sixth moves.

**Update.** The [complete 8...g5 refutation](g5/) closes 10...Rh2 via 11.Qxf8 Rxf2 12.Qxe7. The 20-of-21 counts below describe the earlier experiment. Black still has fifteen other eighth moves.

## After 6.Qxa8

Start with **1.c4 Nc6 2.Qb3 Nb4 3.Qxb4 d5 4.cxd5 Qxd5 5.Qxb7 Qxg2**.
Continue **6.Qxa8 Qxh2 7.Qxc8 Qxf2 8.Kxf2 g5 9.Rxh7 Rxh7 10.Qxe8**.
Capturing the king is legal in antichess. Black now has 21 moves.

**10...Rh3 loses to 11.Qxe7**. Both compulsory captures lose against
12.Bxh3. We replayed the assembled 420,256-node strategy on the original
history, including the captured king.

| Black choice | Replies to 12.Bxh3 covered | Replay nodes after Black's choice |
|---|---:|---:|
| 11...Bxe7 | 16 of 16 | 128,058 |
| 11...Nxe7 | 15 of 15 | 292,197 |

The knight branch reuses the earlier 13 checked wins. The two missing
Black moves were **12...g4** and **12...Ng6**. We supply 46,348 and
56,101 nodes respectively. The latter strategy starts with **13.b4**.
One difficult line runs **13...Bxb4 14.Bf5 Bxd2 15.Bxg6 Bxc1 16.Bxf7
Bb2 17.Ke1 Bxa1 18.Kd2**. Changing the search weights and using
endgame values to reject unpromising moves found a 39,826-node tree
starting before 18.Kd2. The certificate contains all moves to terminal
positions and makes no calls to tables during replay.

Three other rook moves fail by transposition. After **10...Rh8**, **10...Rh6**
or **10...Rh5**, play **11.Qxe7**. White has separate checked answers to
**11...Bxe7**. After **11...Nxe7**, **12.Nh3** forces the rook to take on
h3 and **13.Bxh3** is compulsory. The same 15 checked strategies work on
each history. A key difference from the 10...Rh3 line is the missing
White knight. Here **13...Ng6** is defeated by **14.Be6**.

White also defeats **10...f5** in 180,485 nodes. One critical variation
is **11.Qxe7 Nxe7 12.Bh3 Rxh3 13.Nxh3 Ng6 14.Nxg5 Ba3 15.Nxa3 Nh4
16.Kg2 Nxg2 17.Nc2**. Switching the knight move avoided a series of
difficult promotions by Black.

In total, White wins against **20 of 21** replies to 10.Qxe8 in these files.
The remaining move is **10...Rh2**. A Black win there would defeat this
particular White continuation.
The line does not establish the outcome of 8...g5 or 2.Qb3.

## After 6.Qxc7

The Black candidate is **6...Qxh2**. A frontier count of one in an earlier
search referred to 6.Qxc7 itself. The prior plan had reached a path which
the search refused to certify. That count gave no evidence of a near win.

A fresh CPU search kept 57 Black strategies with 17,756 replay nodes.
The [four unproved histories](open.keys) end at three different boards.
The duplicate comes from varying the order of Qxe7 and Rxh7. For the
older 2.Qb3 proposal, replacing 6.Qxc7 by this continuation leaves seven
unanswered histories and the now refuted 11.Qxe7. That proposal must be
revised before any conclusion about 2.Qb3 is possible.

One important barrier follows **7.Rxh2 Bh3 8.Rxh3 a6 9.Qxe7 Nxe7
10.Rxh7 Rxh7 11.f4**. White wins against 22 of 24 replies. Only **11...g5**
and **11...Rh3** remain to test. With **11...g5 12.fxg5 Kd7**, Black wins
against 14 of 17 replies. **13.Na3**, **13.Kd1** and **13.a4** are the
unresolved moves. The [evidence](eleven.zst) is for the stated capture
order. This alternating count illustrates why a large number of checked
positions alone says little about how close the root is to closing.
## Replay from the repository root

Use the [week binaries](../../../) on Linux. Give the script a new output
directory. The full check uses about 900 MiB of scratch. No database, GPU
or tablebase is required.

```sh
p=bench/deterministic/week/recovery/strike/b7c7
w=$PWD/build/cluster-bin
bash "$p/replay.sh" "$w" build/b7c7-replay
```

[replay.sh](replay.sh) checks archive hashes, regenerates legal moves and
replays each strategy with both the array-board and bitboard rules.
It builds `k4` for the complete 11.Qxe7 refutation and `wins` for the
individually answered Black moves after 10.Qxe8. Reusing the 13.Bxh3
strategies requires fresh checks on all three histories. The partial Black
cut is checked separately by full history before the DAG joiner merges
transpositions. The number of replay nodes counts visits in the proof
tree, including repetitions of the same subtree on different paths.

## Repeat selected searches

Use the [reversible sharing experiment](../d3/) for these CPU runs.

```sh
bash "$p/../d3/build.sh" "$w" build/b7c7-tools
bash "$p/search.sh" "$w" build/b7c7-tools build/b7c7-sample be6-1
```

[runs.tsv](runs.tsv) records selected attempts, including partial ones.
Each row gives the label, binary, full history, target color, slot cap,
profile, scale, expansions, slots used, extracted trees, remaining paths
and solver seconds. Split height is 10. Times include search and extraction,
with other CPU jobs active on the same GB10. Independent checks ran
afterwards. No timing comparison with CUDA is implied.

For `wsplit`, build with `GUIDE_LIB` as described [here](../d3/).
Set `WDL` to absolute paths for local tables, separated by colons.
The 6.Qxc7 run `q16` used the [original set](../d3/tables.sha256).
The two `nx` runs also used [these files](more.sha256). Only hashes of
external tables are included. The `nx14` run switched the search to
18.Kd2 in the ...Ng6 line. The `nx16` run at a similar cap left 20
unanswered paths. The selected weights helped on this history. Neither
that observation nor a table value can replace independent replay.

These commands reproduce individual search attempts. Full coverage is
reconstructed by the replay script from the compact certificates.
