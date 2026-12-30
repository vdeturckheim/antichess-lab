# What can White still play after 11...Qa8?

This follows the first [6...f6 path](../b4/) from **1.c4 Nc6 2.b4 Nxb4
3.Qc2 Nxa2 4.Qxh7 Rxh7 5.Rxa2 Rxh2 6.Rxh2 f6 7.Rxa7 Rxa7 8.Nf3 Ra3
9.Nxa3 b5 10.cxb5 Ba6 11.bxa6 Qa8**. The strategy after 11...Qa8
remains open. We tested **12.Ng5** by switching to Black and searching
for one exact counter to each proposed White sacrifice.

## Three priorities after 12...Qxg2 13.Bxg2 fxg5

Of **30 legal White moves, 25 have proven Black counters**. The five
others split into three search priorities. Start with **14.Bc6**, then
**14.Bf1**, and test **14.Rh6** especially for the distinct continuation
**14...Nxh6 15.Bf1**. The other two moves can only win through lines
also accessible by 14.Bc6.

| Continuation | White choices with Black wins | White moves still open |
|---|---:|---|
| 14.Rh4 gxh4 | 22/23 | Bc6 |
| 14.f4 gxf4 | 27/29 | Bc6, Rh6 |
| 14.Rh6 gxh6 | 21/23 | Bc6, f4 |
| 14.Rh6 Nxh6 | 20/23 | Bc6, f4, Bf1 |
| 14.Bc6 dxc6 | 7/22 | 15 moves |
| Rh6 and f4 in either order, with either capture on h6 | 21/22 on each of four histories | Bc6 |

Here is the reduction. After 14.Rh4 gxh4 the sole survivor 15.Bc6
forces 15...dxc6. The same board results from **14.Bc6 dxc6 15.Rh4
gxh4**. Similarly 14.f4 gxf4 15.Bc6 dxc6 commutes. If White instead
plays 15.Rh6, both Black captures require 16.Bc6 for any White win.
Putting the bishop first and following with f4 and Rh6 leaves Black
exactly the same choices and reaches the same two positions. In each
order every exchange ends in a capture, so positions from before the
last capture cannot recur. The verifier checks full FEN equality,
legal response sets and exact counters on both orders. These are
search reductions. Neither 14.f4 nor 14.Rh4 is proved lost.

A further test after **14.Rh6 Nxh6 15.Bf1 e6** leaves only 16.Nb1
and 16.Nc2 out of 15 White moves. Against 16...Ba3, 17.Bxa3 loses in
both cases. After 17.Nxa3 c5 the boards coincide. Both histories again
have Black wins against 13 of 15 White choices, leaving Nb1 and Nc2.
At the earlier **14.Bf1**, White beats 14...e6 with 15.f4 and
14...e5 with 15.d4. Ten of twelve Black replies remain open.

## Reuse across the two outstanding replies to 12.Ng5

After **12...fxg5**, Black counters 13 of 22 White moves. The nine
remaining White candidates are Nb5, d3, d4, f3, f4, g3, g4, Rh4 and Rh8.
Against **13.f4**, White beats 13...gxf4 with 14.g4. The replies
13...Qxa6 and 13...Qxg2 still need answers. Against the latter, choosing
14.Bxg2 forces 14...gxf4, reaching exactly the board after 12...Qxg2
13.Bxg2 fxg5 14.f4 gxf4. This reuses 27 counters. Similarly
**13.Rh4 Qxg2 14.Bxg2 gxh4** reuses 22. Here both captures after
13...Qxg2 are compulsory. In the f4 case White also has 14.Rxg2
and 14.fxg5.

## Replay and regeneration

On Linux from the repository root, with the [week build](../../build.sh)
dependencies installed, run

```bash
d=bench/deterministic/week/alternatives/qa8
tmp=$(mktemp -d)
bash bench/deterministic/week/build.sh "$tmp/bin"
bash "$d/verify.sh" "$tmp/bin" "$d/proofs.tsv.gz" "$tmp/strategies.tsv"
bash "$d/regenerate.sh" "$tmp/bin" "$tmp/rebuilt"
```

The optional export contains 309 Black strategies at Black-to-move
positions and three White strategies at White-to-move positions, with
70,539 tree nodes in all before deduplication. Two
native verifiers check each source tree, the 177 parent strategies
assembled from chosen Black replies, and all 104 transplants. Counts
are per history. A new history requires fresh replay.

[jobs.tsv](jobs.tsv) retains only the 205 successful Black trials
(25,104 source tree nodes), selecting one counter per White move.
[white.tsv](white.tsv) retains all 30 trials from two White sweeps
(262,547,187 expansions and 35.359 summed seconds of search on CPU).
Neither file measures the full exploratory campaign. Columns are
batch, slot cap, complete UCI key, sign relative to side to move,
proof and disproof numbers, expansions, microseconds, state and
suggested move. Zero means unknown. Both use profile 16 and scale 4.
Regeneration uses an empty book, checks expansion counts and compares
the uncompressed certificates byte for byte.
