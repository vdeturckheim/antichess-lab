# Winning against 8...Bh3 with 18.Nc3

In **1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 d6 5.Qxc6 d5 6.cxd5 Qxd5 7.Qxe8 Qxa2 8.Rxa2 Bh3**, White has a verified 117,744-node winning strategy. The [keys](keys.sh) encode the exact histories. This certificate covers the continuation after 8...Bh3 only.

The critical line runs **9.Qxa8 Bxg2 10.Rxa7 Bxf1 11.Rxc7 Bxe2 12.Rxe7 Nxe7 13.Qxf8 Rxf8 14.Ne2 Rxf2 15.Kxf2 g6 16.Nf4 h6 17.Nxg6 Nxg6**. We initially tried 18.Rg1. Its [18...Nh4 certificate](../nh4/) took 16.7 million nodes when expanded, and 18...h5 remained a separate obstacle. Switching to **18.Nc3** covers all seven replies in 44,367 nodes, including a 583-node answer to 18...h5.

| Black reply | White strategy in the archive | Nodes in the stored tree |
|---|---|---:|
| 18...Ne5 | After 19.d3 | 42,248 |
| 18...Ne7 | Full response | 15 |
| 18...Nf4 | Full response | 15 |
| 18...Nf8 | After 19.Kf3 | 1,071 |
| 18...Nh4 | Full response | 343 |
| 18...Nh8 | Full response | 89 |
| 18...h5 | Full response | 583 |

The first CPU pass used 133 million slots with profile 13, scale 4 and depth 8 for frontier extraction. It expanded 124,422,272 nodes and completed five replies. For the two gaps, we started a fresh search on **all 26 legal White moves** after each reply with 4.2 million slots per candidate, profile 16 and scale 4. Three of those 52 searches proved a White win. Five proved a Black win and 44 remained open. Against ...Nf8, 19.Kg3 also worked, with 1,250 nodes. We kept the smaller verified tree. The scripts make no claim that the chosen strategies are minimal.

## Reproduce on Linux

Use the [week build](../../../README.md) and new output directories. The replay checks all [seven strategies](moves.gz) and the [earlier proof rows](../nonh5.gz), discards the five rows tied to the old 18.Rg1 plan and checks the exact legal reply set. It combines the 33 remaining rows with the seven new strategies. Both CPU checkers replay the resulting ancestors. The final `bh3.tsv` must match the recorded SHA-256 digest.

```sh
p=bench/deterministic/week/recovery/pawn/nc3
w=$PWD/build/cluster-bin
bash "$p/replay.sh" "$w" "$PWD/build/nc3-check"
bash "$p/test.sh" "$w"
bash "$p/regenerate.sh" "$w" "$PWD/build/nc3-search"
```

The test rejects missing or duplicate input. Regeneration repeats the two CPU passes from 18.Nc3 and requires identical proof rows. It reuses the earlier certificates for the other branches. The search output includes `g6e5.log` and `g6f8.log` for the two 26-position batches. A negative result in those logs means a loss for Black, the side to move after White's 19th move.
