# 17.Bxa6 leaves one defense in two move orders

After [14...f3 15.exf3](../dxe6last/), both 15...a5 and 15...a6 force **16.bxa6 Rxa6 17.Bxa6**. The first capture is en passant against the double pawn move. White has verified wins against **14 of 15** Black replies in both histories. The [remaining defense](open) is **17...Nf6**. These results apply to one strategy for White.

Six direct replies have [compact proofs](sign.tsv). A further seven have [graph proofs](graph.tsv). The final win, **17...f6 18.Bd3**, combines 11 compact answers with two graph proofs for 18...h6 and 18...f5. The resulting proof has 170,487 states and 90,950 White decisions. Both opening prefixes have been checked. At 17...Kd8 and 17...Kc7 the selected strategies start with 18.h5.

## When should search hand off to the tablebase?

The planner can stop at a small position that the local table classifies as winning. A separate stage still has to construct a complete legal strategy. A premature handoff can make both construction and verification expensive. We varied the largest size at which the planner may stop, while keeping identical pruning through five pieces.

| Reply | Piece cutoff | Search expansions | Certificate states | Longest continuation | Time through both checks |
|---|---:|---:|---:|---:|---:|
| 17...Ke8 | 4 | 5,336,556 | 1,329,006 | 166 plies | 29.12 s |
| 17...Ke8 | 3 | 7,542,138 | 29,769 | 94 plies | 2.87 s |
| 17...Kd6 | 3 | 5,282,350 | 36,469 | 104 plies | 2.59 s |
| 17...Kd6 | 4 | 4,957,972 | 846,650 | 166 plies | 18.17 s |

The three-piece cutoff expanded more positions in each pair. It reduced time to verified proof by a factor of **10.1** and **7.0**, respectively. For Ke8 the completion stage fell from 19.67 to 0.18 seconds. There was a small increase in peak memory. These [matched runs](timing.tsv) used DFPN profile 14, scale 4, 8.9 million search slots and 6.5 million completion steps each. The order was reversed on the second position. Both targets were selected because four-piece strategies had already been found. This single run per setting on two related positions cannot establish a universal cutoff. The two strategies for a position need not make the same decisions.

## Offline replay

From a Linux checkout, verify the original and transferred compact proofs and graph streams with the array and bitboard checkers. No table files or GPU are required. The script also verifies forced moves and equality of the resulting FENs.

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/c6/bxa6
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/white" "$t/bin" "$t/test"
bash "$d/search.sh" "$t/bin" "$t/cold"
```

The [16 compact searches](search.tsv) used 42,320,529 expansions in 12.62 seconds of summed wall time. They ran on a shared GB10 CPU with 453,120 KiB peak RSS. This excludes the [nine graph searches](pilots.tsv), exploratory runs, compilation and verification. [Separate stage timings](times.tsv) cover the successful graph runs.

## Repeat the comparison and regenerate graphs

Use the [pilot](../../../../../recovery/strike/ten-g3/pilot/) and set `WDL` to the colon-separated paths to local antichess WDL and DTZ tables. Different local coverage can affect both plans and timing. The matched experiment checks the [four graph hashes](digests). The full regeneration compares all nine shipped plans and move streams.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/full"
bash "$d/threshold.sh" "$t/full" "$t/pair"
bash "$d/regenerate.sh" "$t/full" "$t/graphs"
```
