# Four surviving defenses to 2.g4

After **1.c4 Nc6 2.g4**, White has checked wins against **18 of 22** Black
moves. The remaining candidates are **2...b5, 2...d5, 2...f5 and 2...Nb8**.
This is a screen of possible Black defenses. Neither 2.g4 nor 1.c4 is
resolved. The number of verified White second moves losing to 1...Nc6
stays unchanged.

The earlier [2...b5 investigation](../forcing/g4/) used a specific
Black plan. Here we generated every Black alternative first, searched
for a White refutation of each, and kept the smallest available verified
witness per move. The [groups](groups) specify the full legal denominators.
Each witness in `census.zst` starts after White's answer and covers every
legal reply from that history. The independent verifiers count 49,023
tree nodes across the 83 witnesses.

| Position | Black options defeated by White | Remaining in this screen |
|---|---:|---|
| 2.g4 | 18/22 | b5, d5, f5, Nb8 |
| 2...b5 3.cxb5 | 5/22 | 17, including Nf6 and Nh6 |
| 2...f5 3.gxf5 | 18/21 | b5, d5, Nb8 |
| 2...f5 3.gxf5 Nb8 4.Qb3 | 16/19 | b5, c6, d5 |
| 2...f5 3.gxf5 b5 4.cxb5 | 12/21 | 9 |
| 2...Nb8 3.Qb3 | 13/20 | 7 |
| 2...d5 3.cxd5 | 1/2 | Bxg4 |

These counts describe the archived witnesses. A move with no refutation
here could lose. The two 4.fxe6 witnesses after 2...f5 3.gxf5 e5 and
3...e6 exercise en passant and an ordinary capture separately.

## A single shared target after 2...d5

White wins against **3...Qxd5** with **4.a4**. After **3...Bxg4 4.dxc6**,
there are three legal Black moves. **4...Bxe2 5.Nxe2** is a checked White
win. The other two moves lead to three histories of interest.

```text
A  4...bxc6 5.Qa4 Qxd2 6.Nxd2 Bxe2 7.Qxa7 Rxa7 8.Nxe2 Rxa2 9.Rxa2
B  4...bxc6 5.Qa4 Bxe2 6.Nxe2 Qxd2 7.Qxa7 Rxa7 8.Nxd2 Rxa2 9.Rxa2
C  4...Qxd2 5.Nxd2 bxc6 6.Qa4 Bxe2 7.Qxa7 Rxa7 8.Nxe2 Rxa2 9.Rxa2
```

All three reach the same position including clocks. We joined 77 supporting
trees (99,044 nodes) by board and reconstructed the White choices along the
[paths](paths). After **9.Rxa2**, White wins against **12 of 13** legal
moves, leaving **9...c5**. The replay rebuilds those twelve strategies
and checks each from all three histories. They sum to 52,018 unfolded nodes
per history. The overlap lets us focus effort on a single continuation.

Two partial assemblies from 3.cxd5 each leave one White decision. The
first visits 58,208 states and the second visits 58,792 states. These
frontiers describe incomplete plans. Their validity as winning strategies
would require a complete replay after filling the gap.

* After **9...c5 10.b4 cxb4 11.Nc3 bxc3 12.Ra4 cxd2**, White has only
  two captures. After 13.Kxd2 White wins against 11 of 14 replies. The
  remaining three are 13...c5, ...f6 and ...g5. After 13.Bxd2 the count
  is 9 of 14.
* After **12.Rg1 cxd2 13.Rxg7**, the Black pawn can take the bishop on
  c1 or the non-royal king on e1. **All ten promotions lose**, including
  both king promotions. The remaining move is **13...Bxg7**. Black wins
  against 14.Bxd2 and 14.Rxd2, each in a 17-node tree. White must try
  **14.Kxd2** to win. White wins against **15 of 21** replies, leaving
  14...e5, ...Ba1, ...Bb2, ...Bc3, ...Bf8 and ...Nf6.

## Offline replay

Run from the repository root on Linux with the weekly build prerequisites,
Bash and zstd. The checks need neither a GPU nor any private database.

```bash
w=bench/deterministic/week
d=$w/recovery/g4-revisit
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/bin"
bash "$w/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white" "$t/result"
```

The script checks hashes, signs, legal sets and JSON trees with the array
and bitboard engines, then independently validates every completed DAG.
The output includes `root.open`, `f5.open` and other legal histories
missing proof, plus `a.open`, `b.open` and `c.open` for the common
9...c5 position. Use `otherKing.open` for the three targets after 13.Kxd2,
`bishop.open` for the five after 13.Bxd2 and `king.open` for the six
after 14.Kxd2. All keys include the original move history.

## Measurements and reruns

The [CPU log](data/cpu.tsv) contains 149 split searches on one low-priority
GB10 CPU thread. These used 1,084,708,897 expansions across overlapping
attempts and 289.36 summed wall seconds. Peak per-process RSS was 939,520 KiB.
The [separate pilot tests](data/pilot.log) used six-piece pruning and
four- or five-piece exits. No provisional table labels enter the proofs.

Six locked GPU batches used 365,915,688 expansions, 11.45 seconds of
resident service time and 30.82 seconds of summed wall time including
contention and replay. Per-round timings and per-history scout scores
are in [data](data/). The two `.skipped` files record excluded prefix
repetitions. The GPU searched broad candidate sets and the CPU pursued
selected targets. These measurements cannot estimate a CPU/GPU speedup
on identical work. All resource totals exclude the test reruns.

To repeat the CPU search that proved 14...f6 15.Bd3, or the second scout
on a configured GPU worker with its existing owner directory, use

```bash
bash "$d/trial.sh" cpu "$t/white" bonus 3 "$t/cpu"
bash "$d/trial.sh" gpu "$t/bin" "$owner" second "$t/gpu"
```

The CPU rerun reproduced the same JSON. The GPU rerun reproduced the same
verified rows with slightly different expansion counts. An exhausted
search, a skipped history or a missing move supplies no result.
