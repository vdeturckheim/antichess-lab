# A knight recapture after 7.d3

The [queen sacrifice](../) leads to **1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2
4.Qxa7 Rxa7 5.Rxa2 Rxa2 6.Bb2 Rxb2 7.d3**. Black must take on b1 or
e2. The earlier 455-node White win against **7...Rxb1** replays here.
Against **7...Rxe2**, this experiment uses **8.Nxe2**.

**8.Nxe2 remains unresolved.** The following counts compare the legal
Black replies with complete White wins in this archive. Rows concern
different positions and cannot be added to estimate a chance of winning.

| Position after | White wins | Black replies still open here |
|---|---:|---|
| 8.Nxe2 | 6/16 | b5, c5, c6, f6, g5, g6, Nf6, Nh6, h5, h6 |
| 8...b5 9.cxb5 | 9/16 | Ba6, f6, g5, g6, Nf6, Nh6, h6 |
| 9...Ba6 10.bxa6 | 7/17 | c5, c6, d5, d6, f6, g5, g6, Nf6, Nh6, h6 |
| 14.Kxe2 in the 8...h5 line below | 13/14 | c6 |

## The same idea on different move numbers

In the **8...b5** line both **9.cxb5** and the answer to **9...Ba6**
are compulsory. If Black instead plays **9...h5**, White wins by
**10.g4 hxg4 11.Bh3**. The CPU search at `b0/1` supplied the subtree
after the pawn exchange. Joining the two preceding moves gives a
46,322-node proof.

Moving the h-pawn immediately makes the task harder. After **8...h5
9.g4 hxg4 10.Bh3 Rxh3 11.f3 Rxh2 12.Rxh2 gxf3 13.Na3 fxe2 14.Kxe2**,
the archive covers every earlier Black deviation from 9.g4 and
thirteen of the fourteen moves here. A 205,167-node proof closes
**14...c5**. For this plan the next target is **14...c6**. After
**15.c5 Qb6 16.cxb6 Nh6 17.Rxh6 gxh6 18.Kf3 Kd8**, the proposed
**19.Ke2 Ke8** repeats the position after 17...gxh6. The search
produced that prefix as an unresolved candidate. The GPU scout refused
the batch before search. Replay confirms the rejection and excludes
19.Ke2 from the plan. This gives no draw verdict.

A separate reuse opportunity arises after **8...b5 9.cxb5 Nf6** or
**9...Nh6**. Both allow **10.b6 cxb6 11.g4 Nxg4** with identical FEN.
The script substitutes the second full history in 211 continuation
certificates and independently replays each. Both knight moves remain
open, including **12.Kd1 Nxh2 13.Rxh2 h6 14.Rxh6 gxh6**.

## Evidence and limits

- [Proof roots](proof.signs) lists full UCI histories, signs relative
  to the player to move and tree sizes. The 35 trees in
  [proof.tsv.gz](proof.tsv.gz) use 260,458 nodes in total. Each starts
  after a Black move. The two independent engines agree on all 35.
- [Seeds](seeds.tsv.gz) contains 1,035 distinct history keys with a
  checked strategy per key. The search graph comes from [plan](plan),
  which records the submitted histories, emitted subproofs and pending
  prefixes, including the [rejected prefix](repeated). It carries no
  trusted outcomes. Zero-step repair composes with a fresh local book.
- [Open](open) lists missing immediate replies in the table.
  [Gaps](gaps) lists 191 outstanding histories in the reconstructed
  strategy, including alternatives at different depths. Another choice
  by White can change that list. Neither file implies a Black win.
- [CPU](cpu.tsv) records 97 split searches on GB10 CPU cores, with
  2,236,747,616 expansions, 518.447 summed search seconds and a maximum
  single-process RSS of 1,648,640 KiB. [GPU](gpu.tsv) records 11 completed
  scout batches, 643 submitted histories, 415,577,187 expansions,
  25.672 seconds of service time and 34.585 summed wall seconds.
  CPU and GPU fed one another different positions. These totals cannot
  establish a speedup. They exclude standalone replay, the pre-search
  rejection and reproduction tests.
- The [raw scout output](scores.tsv.gz) contains run ID, history,
  proof and disproof numbers, expansions, sign, cap, attempts, cumulative
  expansions, first proof and disproof numbers, and rejection flag.
  Zero sign means unresolved.

## Reproduction

Run from the repository root on Linux with Bash, gzip and the
[week build](../../../build.sh) dependencies. Verification is CPU-only.

```bash
w=bench/deterministic/week
d=$w/alternatives/bc6/d3
t=$(mktemp -d)
bash "$w/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin"
bash "$d/rerun.sh" "$t/bin" "$t/cpu" cpu b0/1
```

With an existing resident GPU scout, set `SCOUT_OWNER` to its absolute
directory and run the initial batch below. Omit the final run ID in
either example to repeat all recorded runs of that type. The CPU
example reproduced the recorded node counts. A repeat of `g1` gave
the same 21 signed proof sizes across 49 histories. GPU work counts
can vary with scheduling.

```bash
bash "$d/rerun.sh" "$t/bin" "$t/gpu" gpu g1
```
