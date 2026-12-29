# A narrow gap in a candidate Black strategy

**Update.** The [15.a3 certificate](a3.tsv.gz) and the [joined 10.g4 strategy](../bridge/) now cover both pawn pushes in the e-pawn line. The tables below describe the earlier snapshot. See [11.b3](../rd8/) for a remaining gap on the parallel bishop line.

Start with **1.c4 b5 2.cxb5 d6 3.Qc2 Bb7 4.Qxh7 Rxh7 5.f3 Rxh2 6.Rxh2 Bxf3**. White can capture on f3 with the g-pawn, e-pawn or knight. The frozen [book](line.tsv.gz) contains a Black winning strategy after **7.gxf3** starting with 7...Nc6. Its 29,867 replay nodes cover this one history. The other two White captures remain unresolved in the book.

## Follow the knight line

Try **7.Nxf3 Nc6 8.bxc6 g5 9.Nxg5 Rc8 10.Nxf7 Kxf7**. Black has a verified answer to 20 of White's 21 moves. The outstanding move is **11.Rh6**. Both captures of that rook are compulsory alternatives in antichess. White wins after 11...Bxh6. That leaves 11...Nxh6 as the only candidate for Black on this line.

| Position after | White choices | Checked Black wins | Outstanding move |
|---|---:|---:|---|
| 10...Kxf7 | 21 | 20 | 11.Rh6 |
| 11...Nxh6 | 14 | 13 | 12.g4 |
| 12...Nxg4 | 14 | 13 | 13.Kf2 |
| 13...Nxf2 | 12 | 11 | 14.e4 |
| 14...Nxe4 | 15 | 14 | 15.Ba6 |
| 15...Nxd2 | 3 | 2 | 16.Bxd2 |

Kings can be taken in antichess. Capturing the king on f2 does not end play. After 16.Bxd2, Black has 15 legal choices. The book already contains White wins against 12. The three remaining candidates are **16...Kg6, 16...Kg7 and 16...Bh6**. Each is a search target. A missing certificate is never evidence of a draw.

## Follow the e-pawn line

After **7.exf3 Nc6 8.bxc6 Qc8 9.Rh6 Nxh6 10.g4 Qxg4 11.fxg4 Nxg4 12.Kf2 Nxf2 13.Bd3 Nxd3**, Black has checked answers to eight of nine moves. The choice of capture matters. After **14.a4**, 14...Nxc1 gives White a win. The other capture, **14...Nxb2 15.Bxb2 f6 16.Bxf6 gxf6**, wins for Black. The certificate starting after 14.a4 takes 39,290 nodes to replay.

The missing move is **14.b3**. Here we investigated 14...Nxc1. The table counts all legal White replies for each listed candidate. Each row starts from the previous history indicated by the move numbers.

| Candidate continuation after 14.b3 | White choices | Checked Black wins | Remaining White moves |
|---|---:|---:|---|
| 14...Nxc1 | 10 | 8 | 15.a3 and 15.a4 |
| 14...Nxc1 15.a3 Nxb3 | 8 | 6 | 16.Nc3 and 16.Ne2 |
| 14...Nxc1 15.a4 Nxb3 | 10 | 9 | 16.Na3 |

The two 15.a3 branches give a useful transposition. **16.Nc3 Nxa1 17.Ne2** and **16.Ne2 Nxa1 17.Nc3** reach the same board. Search can share a candidate tree. Each path still needs its own replay because the preceding positions differ.

The [extension](extension.tsv.gz), [14.a4 proof and related paths](closed.tsv.gz) and [further replies](further.tsv.gz) add 428, 10 and 105 histories to the original 326. The [five additional certificates](ne4.tsv.gz) continue 15.a3 Nxb3 16.Nc3 Nxa1 17.Ne2 f5 18.Ne4 fxe4. Black wins against 19.Nc3, 19.Nd4, 19.Nf4, 19.Ng3 and 19.Ng1. The last needs 3,068 replay nodes starting with 19...d5. That leaves 19.a4, 19.Nc1, 19.d3 and 19.d4. The d-pawn moves can transpose after 19...exd3, an en passant capture in the 19.d4 case.

The resulting 874 unique histories take 1,123,157 replay nodes including overlaps. [verify.sh](verify.sh) regenerates the legal replies, checks the gap counts and links the [promotion benchmark](../promotions/) to this evidence. That benchmark follows an alternative 15...e5 continuation after 14.a4 Nxb2 15.Bxb2.

## Reproduce the challenge

The original search input holds 326 independently replayed records totaling 271,137 nodes with overlaps, including alternative defenses on the e-pawn line. The [ordering suggestions](hints.tsv) came from Fairy-Stockfish in antichess mode with 18,000 nodes per query. The moves can guide search only.

Start with the binaries built in the [experiment instructions](../../). From the repository root, use a new work directory for each run.

```bash
p=$PWD/bench/deterministic/experiments/planner
bash "$p/tactics/verify.sh" "$b"
bash "$p/tactics/prepare.sh" "$b" "$w/line"
cd "$w/line"
PASSES=2 SCREEN_RATIO=32 WORKERS=2 BATCH=12 SLOTS=12500000 STEPS=25 \
    bash "$p/run.sh" "$b" "$(( $(date +%s)+1800 ))"
```

The four-worker run split the targets by the optional final argument A, B, C or D of `prepare.sh`. It used the [relative material and opponent slack profile](../../cpu/) with `DISCOUNT=14` and its weighted binary installed as `compact` in a separate binary directory. The command above uses the native baseline by default. To extend the search, pass the completed workspace to [chain.sh](../chain.sh). Full-prefix replay remains mandatory when a strategy transfers between the two move orders.
