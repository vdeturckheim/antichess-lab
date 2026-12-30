# A king promotion wins after 18...c5

After **1.c4 Nc6 2.b4**, White has a strategy that beats 18...c5 on the line below. It uses **21.axb8=K**. In this position **all four other promotions lose**. The full strategy after 18...c5 has [6,550,907 distinct states](result), 4,092,223 White decisions and a longest continuation of 200 plies.

The claim starts at move 18. Black can play **18...Kf7** instead. The nine [gaps](gaps) from 8...b5 consist of that one history and eight earlier alternatives. Neither 8...b5 nor 1...Nc6 is settled here.

## From the opening to the promotion

```text
 1.c4    Nc6   2.b4    Nxb4   3.Qa4   Nxa2   4.Qxa7  Rxa7
 5.Rxa2  Rxa2  6.Bb2   Rxb2   7.e3    Rxd2   8.Kxd2  b5
 9.cxb5  Ba6  10.bxa6  Nh6   11.g4    Nxg4  12.Bd3   Nxe3
13.Bxh7  Rxh7 14.Kxe3  Rxh2  15.Rxh2  f5    16.Ke4   fxe4
17.Ne2   e3   18.fxe3  c5    19.Nbc3  Kf7   20.a7    Qb8
21.axb8=K
```

```text
After 18.fxe3              After 19...Kf7             After 21.axb8=K

8  . . . q k b . .         8  . . . q . b . .         8  . K . . . b . .
7  . . p p p . p .         7  . . . p p k p .         7  . . . p p k p .
6  P . . . . . . .         6  P . . . . . . .         6  . . . . . . . .
5  . . . . . . . .         5  . . p . . . . .         5  . . p . . . . .
4  . . . . . . . .         4  . . . . . . . .         4  . . . . . . . .
3  . . . . P . . .         3  . . N . P . . .         3  . . N . P . . .
2  . . . . N . . R         2  . . . . N . . R         2  . . . . N . . R
1  . N . . . . . .         1  . . . . . . . .         1  . . . . . . . .
   a b c d e f g h            a b c d e f g h            a b c d e f g h
```

White lost the original king on move 16. Antichess kings have no royal status. After 20...Qb8, White must take the queen. [Black wins](other) the knight, bishop, rook and queen versions with trees of 13, 13, 13 and 34 nodes, respectively. White wins against every reply to the king promotion. One continuation is **21...c4 22.Nb5 c3 23.Nexc3 d5 24.Nxd5 Ke6 25.Nxe7 Bxe7 26.Rh6 gxh6**. The final component alone has 1,566,772 states.

| White has just played | Legal Black replies | Checked White wins | What still needs work |
|---|---:|---:|---|
| 9.cxb5 | 16 | 15 | 9...Ba6 |
| 10.bxa6 | 17 | 8 | c5, c6, d6, Qa8, f6, g5, g6, Nh6, h6 |
| 15.Rxh2 | 13 | 12 | 15...f5 |
| 18.fxe3 | 12 | 11 | 18...Kf7 |
| 19.Nbc3 after 18...c5 | 14 | 14 | Complete |
| 20.a7 after 19...Kf7 | 19 | 19 | Complete |

Each row has a different parent. A single reply can contain an arbitrarily hard continuation. Counts cannot be converted into odds or percent completion for 1.c4. The [other move-eight branch](../bridge/) remains a separate obligation.

## The move-order check

**18...c5 19.Nbc3 Kf7** and **18...Kf7 19.Nbc3 c5** reach the middle diagram. The first has a quiet clock of two. The second has a clock of zero and records c6 for en passant, with no pawn able to capture there. The original assembler found a missing entry for the second order. We offered the same move stream under the new history and ran both checkers again. Each accepted 6,335,004 states and a maximum height of 198. This covers only 19...c5 in the second order. Black has other moves.

## Reproduce on Linux

Run from the repository root. No tablebase or GPU is needed for replay.

```bash
w=bench/deterministic/week
d=$w/alternatives/bc6/capture
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$w/bridge/forward/build.sh" "$t/forward"
mkdir "$t/fast"
ln -s "$t/white/join" "$t/white/verify" "$t/forward/verifybits" "$t/fast/"
unset JOIN_EP_HINTS
bash "$d/replay.sh" "$t/week" "$t/fast" "$t/replay"
bash "$d/forest.sh" "$t/fast" "$t/replay" "$t/c5"
zstd -qdc "$d/other.zst" >"$t/promotions"
"$t/week/check" <"$t/promotions" | cmp - "$d/other"
"$t/week/bits" <"$t/promotions" | cmp - "$d/other"
```

The [first pass](replay.sh) verifies 148 trees and 21 compressed decision streams independently. It rebuilds the partial strategy after 8...b5 and requires the exact nine gaps. The [second pass](forest.sh) takes only the 59 trees and 14 streams below 18...c5 and checks the three complete roots. The last two calls verify the four Black wins. [First](replay.time) and [second](forest.time) runs took 181.84 s and 93.45 s on a shared GB10. The files record elapsed seconds, user CPU seconds, peak KiB and exit status. The passes overlapped on the original machine.

## Search data

* [GPU batches](batches.tsv) and the [per-history trace](trace.zst) include sibling searches and capped attempts. Decode with `zstd -qdc`. Each trace row gives stage, full UCI history starting with x, proof and disproof numbers, expansions, signed outcome and cap. A zero outcome means unknown. The sign refers to the player to move. Stage names identify scratch runs. The [21 checked graphs](signatures) have White to move.
* For graph number N, `N.zst` contains the [rank encoding](../../../recovery/strike/ten-g3/pilot/ranks.cpp). [Component counts](components.tsv) give ID, states, decisions and forced decisions. [Counters](search.tsv) and [times](time.tsv) cover successful components only. Table lookups are search hints. The [pilot](../../../recovery/strike/ten-g3/pilot/) used four-piece exits, six-piece filtering, profile 13, scale 4 and a reset depth of 22 for packed completion. Search results depend on locally available tables. Replaying the decision streams checks the claims without those inputs.
* The partial join visited 10,310,050 states after merging overlapping strategies. Component sizes, GPU expansions and final proof states measure different work. The timings omit exploratory attempts and do not estimate time to solve the opening.

## Reusing a move with an inactive en passant field

The two move orders give a regression test for [the joiner](../../../bridge/join.cpp). It originally missed the move after 18...Kf7 19.Nbc3 c5. Looking up a move without the c6 field worked because White has no pawn on b5 or d5. The two [replay results](result) agree.

Set `JOIN_EP_HINTS=1` to try this automatically when a move is missing. The lookup considers a suggestion only if neither position allows an en passant capture. Normal lookup still takes priority. It keeps history, board identity and cycle checks unchanged. The option is off by default and inactive with `JOIN_SELECT`. A new root must still pass both checkers.

Using the same paths and temporary directory as above, compare the raw assembly decisions before the script's manual fallback. In [the baseline](strict.tsv) the final column shows one missing move on the last row. In [the second run](hints.tsv) it shows zero. Each run ultimately verified the same three claims. This saves manual intervention on a history change. Both runs still pay for full replay.

```bash
g++ -O3 -std=c++23 -march=native -I. "$w/bridge/test-ep.cpp" -o "$t/test-ep"
"$t/test-ep"
cmp "$t/c5/out" "$d/strict.tsv"
JOIN_EP_HINTS=1 bash "$d/forest.sh" "$t/fast" "$t/replay" "$t/ep"
cmp "$t/ep/out" "$d/hints.tsv"
cmp "$t/ep/verify" "$t/c5/verify"
```

The [unit tests](../../../bridge/test-ep.cpp) cover both colors and both directions. They include a board where a normal capture is available in either history and only one history also permits en passant.

With the [single-pass bitboard checker](../../../bridge/forward/), automatic assembly and replay took [109.95 s](automatic.time), compared with [93.45 s](forest.time) using a manual transfer for the third history. Automatic assembly traverses the third history itself. The original bitboard checker also accepted all three proofs in a [224.27 s run](original.time) using `"$t/white"` in place of `"$t/fast"`. These are single observations on a shared worker.
