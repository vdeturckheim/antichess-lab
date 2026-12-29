# A narrow gap in a candidate Black strategy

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

## Reproduce the challenge

The input holds 326 independently replayed records totaling 271,137 nodes with overlaps, including alternative defenses on the e-pawn line. The [ordering suggestions](hints.tsv) came from Fairy-Stockfish in antichess mode with 18,000 nodes per query. The moves can guide search only.

Start with the binaries built in the [experiment instructions](../../). From the repository root, use a new work directory for each run.

```bash
p=$PWD/bench/deterministic/experiments/planner
bash "$p/tactics/prepare.sh" "$b" "$w/line"
cd "$w/line"
PASSES=2 SCREEN_RATIO=32 WORKERS=2 BATCH=12 SLOTS=12500000 STEPS=25 \
    bash "$p/run.sh" "$b" "$(( $(date +%s)+1800 ))"
```

The four-worker run split the targets by the optional final argument A, B, C or D of `prepare.sh`. It used the [relative material and opponent slack profile](../../cpu/) with `DISCOUNT=14` and its weighted binary installed as `compact` in a separate binary directory. The command above uses the native baseline by default. To extend the search, pass the completed workspace to [chain.sh](../chain.sh). Full-prefix replay remains mandatory when a strategy transfers between the two move orders.
