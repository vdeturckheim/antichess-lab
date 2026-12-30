# What carries over from 2.Qc2?

**Three histories remain open** under the fourth [2.Qb3 key](../keys) and 8...Nh6. This is a partial Black strategy plus checked White counterexamples to alternative Black moves. Neither side has a verdict at this key.

## The missing f-pawn

Compare 1.c4 Nc6 2.Qb3 b5 3.Qxb5 Nb4 4.Qxd7 Qxd7 with the [older line](../../FINISH.md) 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 Nb4 5.Qxd7 Qxd7. After matching the four knight and recapture continuations, the only difference in material and placement is the black pawn on f7.

Across the four paired positions, 1,381 two-ply continuations are legal in both. The 168 unique to Qb3 start with ...f5 or ...f6. All 84 unique to Qc2 start with ...Kf7. Of 617 distinct descendant witnesses from queen8, scoopfollow and stitched19, 210 failed prefix replay and 405 had a legal prefix but no reusable proof. [Two small proofs](lift.sign) survived under 8.gxh3 Kd7, one unchanged and one adapted via [Sketch](../../../parallel/adapt.hpp). The [counts](counts) follow the key order.

## The exact match after 9.c5

Follow 5.Nc3 Nxa2 6.Nxa2 Qxd2 7.Kxd2 Bh3 8.gxh3 Nh6. The [earlier screen](../race/deeper/) covers 18 of 19 White replies. The remaining 9.c5 reaches the same position as [2.Qa4](../../../alternatives/qa4/joins.txt) with 4...Bxd7 5.Nc3 Nxa2 6.Nxa2 Nh6 7.c5 Bh3 8.gxh3 Qxd2 9.Kxd2. Either queen route works with either capture order.

Continue 9...Ng4 10.hxg4 f5 11.gxf5. Both 11...g6 and 11...g5 force 12.fxg6 hxg6, the second via en passant. All eight histories reach the same FEN. Each passes both replay engines for 42 Black witnesses and [61 White counterexamples](counters.sign). Some counterexamples overlap the earlier archive. The three missing histories in this strategy are

- 13.Kc2 Rxh2 14.Rxh2 Bh6 15.Bxh6
- 13.Kc3 Rxh2 14.Rxh2 Bh6 15.Bxh6
- 13.Nf3 Rxh2 14.Nxh2 Rd8 15.Kd1

[Coverage](coverage) lists the move suffix from 12...hxg6, legal Black move count, checked White wins and unclassified moves. After either king move and 14.Rxh2, White wins against 12 of 14 choices, leaving ...Bh6 and ...g5. After 14...g5 15.Bxg5, only ...Bh6 remains unclassified for Kc3, and ...Bg7 and ...Bh6 for Kc2.

## Reproduce on Linux

Use GNU utilities, gzip, zstd and a C++23 compiler from the repository root.

```sh
week=bench/deterministic/week
d=$week/recovery/qb3-b5/qc2
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/audit"
bash "$d/rebuild.sh" "$t/bin" "$t/rebuilt"
```

Replay writes the Qb3 plan inputs to `keys.9.combined` and `keys.9.open`, and the Qa4 equivalents to `qa4.9.*`. Each combined file has 60 Black witnesses. The rebuild uses [selected White answers](requests) as hints, runs CPU split at 260,000 slots, profile 14, scale 6, combines the trees and compares the result byte for byte before checking both ways. No search timeout contributes a verdict.
