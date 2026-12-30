# 8.Qxf8 and two ways to prove a promotion ending

**8.Qxf8 remains open.** The exact opening is 1.c4 Nc6 2.Qc2 f5 3.Qxf5 b5 4.Qxb5 d6 5.Qxc6 d5 6.cxd5 Qxd5 7.Qxe8 Qxg2 8.Qxf8. White has verified wins against two of five replies, both with 9.Qxg7. The following counts come from the certificates here. Missing moves remain unclassified.

| Black reply | Checked outcome | Next test |
|---|---|---|
| 8...Qxg1 | White wins, 23,000 distinct positions | Complete |
| 8...Qxh1 | White wins, 17,667 distinct positions | Complete |
| 8...Qxf1 | Black beats three of five captures | 9.Kxf1 covers 18/20, leaving ...Bf5 and ...Nh6. Also try 9.Qxe7. |
| 8...Qxf2 | Black beats five of six captures | Only 9.Kxf2 remains, with 8/20 covered. Test ...Bd7 and ...Nh6 first. |
| 8...Qxh2 | Black beats three of five captures | 9.Rxh2 covers 14/20. After 9.Qxg7 only 9...Qxf2 remains. |

After **8...Qxh2 9.Qxg7 Qxf2 10.Kxf2** we can now verify 12 of 18 replies. The six remaining are ...a6, ...c6, ...Nf6, ...Nh6, ...h5 and ...h6. This is local coverage and gives no percentage estimate for proving the opening.

## A small retrograde search after 10...Rb8

One line reaches **24.a4 Kxf1 25.a5 Kxg1** with a white rook and pawn against a black king. The [15 starting histories](collector/input) vary the move before ...Kxg1. Shared depth-first proof-number search with 9.8 million slots per independent root found two Black wins and left 13 positions unresolved after 99,265,575 total expansions. The [C++ solver](collector/three.cpp) instead enumerates the descendants once and propagates White wins backward from terminal states. A White node needs one winning successor. A Black node needs every successor to win for White. Each chosen edge decreases a finite rank. Non-winning or unknown ranks alone certify nothing.

Across 2,007,187 states and 20,624,123 stored reverse arcs the solver produced all 13 White strategies. Both checkers replay them and separately verify the two immediate [Black wins](collector/refutations.tsv). The decisive 25.a5 witness closes **10...Rb8**, with 3,564,853 unfolded nodes, 6,776 distinct positions, 4,175 recorded decisions and 64 plies. The comparison measures coverage under one DFPN budget. Search expansions and distinct retrograde states have different costs.

## A four-piece strategy after 10...Bf5

The critical line goes through 18.d4 exd4 19.Be3 dxe3 20.Kf2 exf2 **21.Rc4**. Against 21...f1=K, the [guided strategy](../../forcing/guide/) uses **22.e4**. The [promotion certificate](promotion/) needs no tablebase to replay. Combining it with the other verified lines proves a White win after 10...Bf5 with 4,117,654,980,832,833,749,866 unfolded nodes, 1,100,605 distinct positions, 705,901 recorded decisions and 154 plies.

## Reproduce on Linux

Run from the repository root. The first replay regenerates the three-piece strategies, checks both rule implementations and builds the deeper certificates at their original prefixes. The last command repeats the 15 independent DFPN trials.

```sh
week=bench/deterministic/week
p=$week/recovery/pawn
tmp=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$tmp/w"
bash "$p/nh4/build.sh" "$tmp/w" "$tmp/white"
bash "$p/xf8/replay.sh" "$tmp/w" "$tmp/white" "$tmp/results"
bash "$p/xf8/retry.sh" "$tmp/white" "$tmp/w" "$tmp/baseline" {91..105}
```

The results directory contains direct, rb8 and bf5 DAGs and exact unanswered histories in the *.open files. The [trial log](trials.tsv) covers 157 CPU searches with 4,344,588,723 total expansions including repeated positions. Durations are solver seconds under shared load, excluding independent replay, DAG composition, the separate guided search and the retrograde pass. A timeout has no evidential value.
