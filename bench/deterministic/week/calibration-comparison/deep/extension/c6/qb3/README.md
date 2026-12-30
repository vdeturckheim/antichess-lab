# Two White plans leave the same two knight moves

After [9...g5](anchor), both **10.Qb3** and **10.Ke3** give White verified wins against 21 of the 23 legal Black replies. The only moves left in both cases are **10...Nd5** and **10...Ne6**. This gives a way around the difficult 10.b5 [rook line](../rook/). The two plans lead to different boards. Neither has a complete proof.

## The forced captures

Each of the four knight moves leaves White exactly one legal reply. The next column counts complete White wins against the legal Black continuations at that position.

| Route | Checked White wins | Unresolved Black replies |
|---|---:|---|
| 10.Qb3 Nd5 11.Qxd5 | 16 of 18 | Rc8 and Rd8 |
| 10.Qb3 Ne6 11.Qxe6 | 0 of 2 | dxe6 and fxe6 |
| 10.Ke3 Nd5 11.Qxd5 | 9 of 18 | [nine histories](open) |
| 10.Ke3 Ne6 11.Qxd7 | 0 of 1 | Kxd7 |

On the first line, **11...Rd8 12.Qxg5** has 16 verified replies out of 17. Only **12...a5** remains. On the second line, **11...fxe6 12.b5** also has 16 verified replies out of 17. Only **12...Rd8** remains. These are separate strategies for particular positions. Even a complete descendant would cover just its own branch. All [counts](counts) are local to their histories.

## Why 10...a5 fails after 10.Ke3

White can play 11.Qxd7. A difficult continuation in the proof went 11...axb4 12.Qxe8 Rxe8 13.Ba3 bxa3 14.Kd4 Nd5 15.Kxd5 e6 16.Kxe6 fxe6. Both kings have been captured. From there the selected continuation is 17.f4 gxf4 18.h4 f3 19.exf3 Bg7 20.f4 Bxa1 21.Nh3 Be5.

The final search in this line expanded 9,774,246 nodes and produced a 5,545-node tree. Adding the saved siblings and checking all required replies yielded a **51,203-node White win at 10.Ke3 a5**. It is the row ending in `d2e3a7a5` in the [combined results](checked.tsv).

## Replay or extend

From the checkout root on Linux, use the same [week build](../../../../../) and tools as the [rook study](../rook/). No tablebase data or GPU is needed.

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/c6/qb3
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/offline"
bash "$d/search.sh" "$t/bin" "$t/fresh"
```

The [archive](wins.zst) stores 186 compact JSON proof trees with their full histories. The replay verifies all of these and their [signs](sign.tsv). It also checks the four forced captures and reconstructs parents. The array and bitboard passes over all 208 results took 0.28 and 0.57 seconds respectively. Each checked row records the history, sign for the side to move and number of nodes. The negative test removes the 21...Be5 tree and confirms that 10...a5 reopens for 10.Ke3.

The [92 selected cold runs](search.tsv) expanded 162,606,623 nodes using shared DFPN at scale 4. Summed per-process wall time was 37.44 seconds and maximum RSS was 583,680 KiB on a shared GB10. These measurements exclude compilation, exploration, composition and verification. The rerun compares all deterministic search counters and the exact JSON output.

To try an extension, append full-history JSON certificates to the replay input and rerun assembly. The `selected` file contains verified White wins for the listed Black replies. Each row in `open` remains unresolved by this collection.

```bash
cat "$t/offline/trees" extra.tsv >"$t/more.tsv"
bash "$d/assemble.sh" "$t/bin" "$t/more.tsv" "$t/extended"
cat "$t/extended/open"
```
