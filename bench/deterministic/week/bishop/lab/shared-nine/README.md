# Can White force a win after both 7...Na6 and 7...g5?

We have **11 checked White wins and eight open replies** at one position common to both routes. The [bishop strategy](../../) starts with **1.c4 b5 2.cxb5 d6 3.b6 axb6 4.g4 Bxg4 5.f3 Bxf3 6.Nxf3 Rxa2 7.Rxa2**. Then either

* 7...Na6 8.Rxa6 g5 9.Nxg5, or
* 7...g5 8.Nxg5 Na6 9.Rxa6.

```text
8 . . . q k b n r
7 . . p . p p . p
6 R p . p . . . .
5 . . . . . . N .
4 . . . . . . . .
3 . . . . . . . .
2 . P . P P . . P
1 . N B Q K B . R
  a b c d e f g h

Black to play
```

All four GB10s regenerated the legal replies and verified 22 histories with 51,402 expanded tree nodes in total. Each pair represents one board. The two checks retain both prefixes so that repetition and the draw clock are assessed on each route separately.

| Status at this checkpoint | Black ninth moves |
|---|---|
| Verified White win via CUDA | c5, c6, d5, e5, f5, Qd7, Bg7, Bh6, Nf6 |
| Verified White win via CPU retry | b5, Qc8 |
| Unresolved | Qa8, Qb8, e6, Kd7, f6, Nh6, h5, h6 |

Finishing all eight for White would answer the [last missing reply](../) to 8.Nxg5 on the second route. The first route still has other defenses. Even complete success here would leave other decisions in the 3.b6 strategy open.

## Discover and verify

The [script](study.sh) regenerated 19 replies for each history and split the pairs across four workers. A CUDA scout with 4M slots per board found nine strategies. Its adaptive filter escalated none of the other ten. We explicitly retried all ten on CUDA at 64M slots each, without a new proof. CPU repair then found two additional wins on the first step, using profile 16, 28.5M starting slots and a six-step cap. Both were checked again with the alternative prefix.

The first and second CUDA runs recorded 4,508,505 and 77,868,719 expansions, respectively. CPU retries recorded 1,065,657,050. This is a sequence of targeted searches on different samples and budgets. The counts cannot establish a speed ratio.

With the [week tools](../../../build.sh) built on Linux using `CERT_NODES=2000000`, set `w` to their directory. Offline verification requires C++23, Bash and zstd. Run from the repository root.

```bash
d=bench/deterministic/week/bishop/lab/shared-nine
t=$(mktemp -d)
bash "$d/study.sh" "$w" "$t/check" replay
```

For discovery set `rank` to 0, 1, 2 or 3 on the corresponding worker. Set `OWNER` to a running [CUDA service](../../../gpu/). The successful run also writes a replayable package to `evidence`.

```bash
bash "$d/study.sh" "$w" "$t/run" run "$rank" "$OWNER"
```

Each of [0](rank0/), [1](rank1/), [2](rank2/) and [3](rank3/) includes the zstd-compressed strategies, both prefixes, mover signs and sizes. The [GPU records](../../../gpu/) carry a leading stage name. The two lines in `times` are the initial and retry timings. CPU reports give history, target, steps, sign, size, open positions, graph size, hits and inserts. Timing fields are elapsed seconds, user seconds, peak KiB and exit code. GPU client RSS excludes the resident service. [CPU traces](../../../final/a3/) are prefixed by the Black move.
