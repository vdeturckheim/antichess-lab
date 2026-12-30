# Two remaining Black replies to the 7.e3 plan

This audit starts after **1.c4 Nc6**. It fixes White's choices through
**2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2 6.Bb2 Rxb2
7.e3 Rxd2 8.Kxd2**. The archived proofs leave **8...b5** and **8...c5**
open. Losing either line could still allow White to change an earlier
move. Winning both would suffice for this one Black opening reply.
Other Black answers to 1.c4 require their own strategies.

| White move | Black replies | Verified White wins | Continuation or gap |
|---|---:|---|---|
| 2.b4 | 1 | | Nxb4 |
| 3.Qa4 | 1 | | Nxa2 |
| 4.Qxa7 | 2 | Nxc1 | Rxa7 |
| 5.Rxa2 | 1 | | Rxa2 |
| 6.Bb2 | 1 | | Rxb2 |
| 7.e3 | 2 | Rxb1 | Rxd2 |
| 8.Kxd2 | 16 | b6, c6, d5, d6, e5, e6, f5, f6, g5, g6, h5, h6, Nf6, Nh6 | b5, c5 |

[Both routes](../overlap/) can reach a common position on move eleven. The checked wins cover 9 of 19 replies there. Against 11...e5, the continuation 12.Na3 needs only 12...Qg5.

## What the checks establish

1. The two engines replay the [sweep](../sweep.tsv.gz) wins after
   4...Nxc1 and 7...Rxb1, plus twelve [DFPN](../dfpn.tsv.gz) wins
   after 8.Kxd2. These fourteen trees have 27,314 nodes in total.
2. The [c6](../joint/) and [Nh6](../joint/nh6/) scripts rebuild the
   two larger proofs from their original components. Both DAG
   verifiers check the 7.e3 histories, including prior moves and the
   draw clock. The individual strategies use 1,020,155 and 9,954,821
   states respectively. Their internal states may overlap.
3. The [bitboard traversal](edges.cpp) consumes these verified roots
   by exact history. The mailbox engine independently enumerates each
   legal response. Both find the same [24 replies](route.tsv). Six
   continue down the selected line, sixteen enter a verified White
   win and two have no witness. These counts do not measure the
   fraction of search effort completed.
4. The White joiner walks the combined strategy starting after
   1...Nc6. The audit requires its incomplete-proof exit status and
   checks the reason, complete move history and FEN against
   [both missing positions](pending.tsv). A cycle, an unsafe history
   or a further missing move fails the audit. There is no win or draw
   certificate for the root here.

## Replay

Run on Linux from the repository root with Bash, gzip, zstd and the
[week build](../../../build.sh) dependencies. The checks need neither
tablebases nor a GPU. Leave the two output directories new.

```bash
week=bench/deterministic/week
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
nice -n 17 bash "$week/alternatives/bc6/bridge/replay.sh" "$t/bin" "$t/audit"
```

The script builds the White tools if needed. An existing build can
be provided through `WHITE_DAG_BIN`. Under the audit directory, the
selected tree rows are in `trees`, the two DAGs in `c6/a.merged` and
`nh6/merged`, and the joiner's full diagnostics in `failures`. All
large proof material stays in the input archives and temporary output.

## Measured cost

The combined traversal visited **10,407,111 distinct states** and
reported exactly two missing moves from White's side. This state count
describes the joined partial strategy. Only the complete subproofs
carry independently checked outcomes. Removing the 4...Nxc1 root
from the bitboard input in a negative test exposed a third gap, and
a duplicate root was rejected.

The [stage timings](measurements.tsv) were measured under load on
GB10 with GNU time. The two subtree replays ran concurrently. The
route check followed, including the full join, and used 47.82 seconds
with a peak RSS of 3,145,216 KiB. These measurements exclude builds.
The reproduction script runs the stages one at a time.
