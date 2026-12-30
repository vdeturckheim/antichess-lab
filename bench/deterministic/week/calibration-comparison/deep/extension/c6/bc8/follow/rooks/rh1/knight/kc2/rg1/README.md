# Black wins after 26.Kc3

In the [1.c4 c6 line](../../../../../rh4/), **26.Kc3 loses to 26...Bxc1 27.Rxc1 Rg8**. Both captures are compulsory. The [strategy](strategy.zst) covers all 29 White replies to 27...Rg8, including both difficult rook offers. This eliminates one of the four surviving rook recaptures after 25.Rh4 Bh6. The sibling 26.Kc2 and the two recaptures after 26.Rf4 still require their own analysis.

```text
After 26.Kc3              After 27...Rg8           After 29...hxg1=B

8  . . k . . . . r       8  . . k . . . r .       8  . . k . . . r .
7  . . . . p p . n       7  . . . . p p . n       7  . . . . p p . n
6  . . . . . . . b       6  . . . . . . . .       6  . . . . . . . .
5  . . . . . . . P       5  . . . . . . . P       5  . . . . . . . P
4  . . . . . . . R       4  . . . . . . . R       4  . . . . . . . .
3  . . K . . . p .       3  . . K . . . p .       3  . . K . . . . .
2  P . . . . . . .       2  P . . . . . . .       2  P . . . . . . .
1  R . B . . . . .       1  . . R . . . . .       1  . . . . . . b .
   a b c d e f g h          a b c d e f g h          a b c d e f g h
```

The three full-history [results](signs) agree under the array and independent bitboard engines. Each row includes the next rows as subgraphs. Their sizes overlap.

| Black to move after | Winning reply | Distinct states | Black choices | Longest line |
|---|---|---:|---:|---:|
| 26.Kc3 | Bxc1 | 7,882,454 | 4,974,437 | 246 plies |
| 28.Rh2 | gxh2 | 5,763,495 | 3,666,874 | 202 plies |
| 29.Rg1 | hxg1=B | 5,759,312 | 3,664,546 | 200 plies |

## Why this branch closed

Of 29 choices after 27...Rg8, the [first study](../../../../) covered 27. The [28.Rg4 strategy](../../rh2/) covered the next. **28.Rh2 gxh2** presents 19 more choices. Fourteen had early proofs. The [a4](../../last/), [a3](../../a3/), [Kc2](../) and [Ra1](../ra1/) studies supplied four others. The last move was **29.Rg1**, which Black answers by capturing the rook and promoting to a bishop.

The bishop promotion allows eleven White moves. Five had short proofs, and 30.Kd4 loses after [30...Bxd4](../../last/). The [Kc2 transfer](../transfer.tsv) already covered 30.Kc2 f5. We also played **...f5** after 30.Kb2, Kb3, Kb4 and Kd2. The four histories then have 42 White replies in all.

| Route through the 42 replies | Histories | How they were handled |
|---|---:|---|
| King arrives on a previously covered square | 11 | Reuse Kc2 and Ra1 descendants |
| Pawn advances to a3 or a4 | 6 | Exchange the order of pawn and king moves |
| King arrives on a1, a3, a4, a5, b5 or e1 | 9 | Six new verified wins with 31...Ng5 |
| Short proofs | 15 | Finite trees, including a forced capture after Ke3 |
| 31.Kc5 Bxc5 | 1 | Two short trees and a [59-state graph](a4.sign) for 32.a4 |

The [routing table](routes.tsv) identifies each history. Its [generator](map.sh) compares the piece placement, side, castling field and legal moves in every proposed transfer. When 31.a4 creates an inert a3 en passant marker, the two board keys can differ until Black moves. The [join](connect.sh) uses a legal first move from the alternate order, then resumes on exact board keys. It keeps the new history and quiet clock for independent replay. A board match alone does not prove a win.

## Recheck without network or tables

Run on Linux from the repository root with Bash, C++23, zstd and the week build dependencies. The first replay covers the whole claim. The next one extracts 28.Rh2 and 29.Rg1 and replays them separately. The map test checks the proposed transpositions.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/kc2/rg1
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/replay.sh" "$t/week" "$t/top"
bash "$d/extract.sh" "$t/week" "$t/sub"
bash "$d/map.sh" "$t/week" "$t/map" >"$t/routes"
cmp "$t/routes" "$d/routes.tsv"
```

## Reconstructing the proof

[Screening](screen.tsv) supplied [17 finite trees](direct.tsv) in seven runs. To reproduce them without tables, use the native split binary in `$t/week/jobs/split` or an equivalent native split build. The six [knight searches](search.tsv) each started after 31...Ng5 with profile 13, scale 4, four-piece exits, six-piece pruning and a 53M slot limit. They produced 69,638,292 expansions in 40.70 summed seconds. The [six completed proofs](six.tsv) took another [317.70 summed seconds](complete.tsv), including 227.81 seconds in the guide. Completion and verification dominated this sample. Timings are shared-machine observations summed over individual runs. They exclude earlier donor searches.

For the second part, export `WDL` as absolute, colon-separated antichess table directories. Setting `RECORDED=1` before `discover.sh` loads [recorded proposals](plans.zst) instead of regenerating them. They still require completion and dual replay. The separate 32.a4 result used profile 13, scale 4, a 70M slot cap and four-piece exits. Its [plan](a4.plan), [timings](a4.tsv) and [explicit graph](a4.dag) are included. The `plan` row measures the pilot and `find` measures completion.

```bash
bash "$d/screen.sh" "$t/week/jobs/split" "$t/week" "$t/screen"
bash "$w/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/discover.sh" "$w" "$t/pilot" "$t/six"
bash "$d/connect.sh" "$t/week" "$t/six" "$t/forest"
bash "$d/check.sh" "$t/week" "$t/forest" "$t/check"
```

The [join timing](connect.time) includes importing earlier strategies, reading the 17 short trees and constructing all three final streams. The [array](verify-dag.time) and [bitboard](verify-dag-bits.time) measurements cover all three roots. The [standalone check](replay.time), [two extractions and checks](extract.time) and [screen reproduction](screen.time) are additional tests. Each `.time` file records elapsed seconds, user seconds and peak resident KiB. All final decisions are explicit. No WDL or DTZ value is accepted as a terminal proof.
