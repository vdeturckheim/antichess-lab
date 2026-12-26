# Sharing White strategies below 6...Bc5

**Later result.** [The combined replay](../../proving-c4/qxa2/) proves a White win after 5...Qxa2 under the public giveaway tables. The original checkpoint follows.

The [Swiss opening search](../swiss/) left **6...Bc5** unresolved.
This checkpoint proves two White wins below that move. It leaves 6...Bc5 open.

Play **1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5 5.Qc2 Qxa2 6.Rxa2 Bc5
7.Qxh7 Bxf2 8.Qxg7 Bxe1 9.Qxh8 Bxd2 10.Qxg8 Bxc1 11.Qxe8 Bxb2 12.Rxb2**.
The king captures are legal in antichess. Kings have no royal status.
White wins by running out of men or legal moves and captures are compulsory.

| Black reply | White move | Strategy | Distinct states | Expanded nodes | Maximum plies |
|---|---|---|---:|---:|---:|
| 12...Nc6 | 13.bxc6 | [nc6.dag](nc6.dag) | 21,524 | 100,320 | 62 |
| 12...e5 | 13.Qxc8 | [e5.dag](e5.dag) | 29,339 | 648,129 | 74 |

Both strategies can reach the same FEN via **12...Nc6 13.bxc6 e5
14.Qxc8 Rxc8** or **12...e5 13.Qxc8 Nc6 14.bxc6 Rxc8**.
[The assembler](joined.sh) checks equality of the two FENs, reuses
the subproof and replays each earlier strategy independently.
The lengths bound the supplied strategies. Shorter proofs may exist.

The 13 replies to 12.Rxb2 include four remaining targets, **a6, a5, c5,
f6**. The seven other wins are in wave b7 (rows 140–141, 143–146)
and b18 (row 4). Neither those wins nor the two assembled strategies
imply that 12.Rxb2 wins against every defense.

## Reproduce

Run from repository root on Linux with Bash, GCC supporting C++23,
GNU tools, taskset and GNU time. Replay needs no solver or GPU.

```sh
bench/bishop/replay.sh
```

This independently reconstructs each position from UCI moves, uses the
[White array-board checker](../swiss-white/white-dag.sh) to verify every
reply, checks the FEN clock and rejects cycles. Each root assumes fresh
repetition history. The [manifest](certificates.tsv) lists archive member,
expanded size and path. The [joined strategies](joined.tsv) additionally
record distinct states, White choices, maximum plies and maximum quiet run.

To repeat the search, use a disposable checkout with a fresh build directory
and allow 10 GiB per worker plus system headroom. Set ARCH_FLAGS=-march=native
on x86. The command updates the evidence files.

```sh
CORES='0 1 2 3' bench/bishop/run.sh
```

One GB10 host ran 3,324 CPU trials with 35,948,821,087 total expansions,
8,981.78 summed worker seconds and peak single-worker RSS of 6,791,680 KiB.
Workers and waves overlapped. The reproducible script serializes waves.
Among the [raw trials](trials.csv.gz), 1,433 produced verified strategies
and 1,891 were unknown. Selecting the smallest verified strategy per exact
path leaves 1,425 paths plus the two assembled wins. Transpositions can
count more than once. No historical priority is claimed.
