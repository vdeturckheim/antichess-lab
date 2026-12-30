# 19.Kc5 after the c2 retreat

Black wins by **19...dxc5** here, too. This completes the companion
case to [19.Kc5 after 17.Nb1](../kc5/). The knight on c2 gives White
more legal replies and requires a separate strategy.

```text
1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5 9.Kc3 Qc7 10.Na3 Qxh2
11.Rxh2 d5 12.Rxh7 Rxh7 13.cxd5 c4 14.Kxc4 Rh3
15.Nxh3 Bxh3 16.gxh3 Kd8 17.Nc2 Nh6 18.d6 exd6 19.Kc5

3k1b2/1p3pp1/3p3n/2K5/8/4P2P/2N2P2/5B2 b - - 1 19
```

With the [parent archive](../) and the [19.Na3 result](../na3/),
White has now lost **18 of 20** choices here after 18...exd6.
The remaining candidates are **19.Kb4** and **19.Kd3**. These are
also the two outstanding moves on the 17.Nb1 route. A different
18th move and the earlier choices still need attention. Neither
17th move has been refuted at its root.

## Joining strategies across a move-order swap

The [scout batches](gpu.tsv) contain both knight retreats and
exploration of alternative continuations. The scout gave 13 Black
certificates for 15 legal White replies to 19...dxc5 after 17.Nc2.
Two more continuations required deeper search.

* **20.Nb4 cxb4** left ten White replies. Seven had short
  certificates and three needed CPU searches.
* **20.Ba6 bxa6** left nine White replies. Only 21.Na3 had
  a short certificate. Six more were solved by individual CPU
  searches. The [requests](request.tsv) include those six and
  the previous three. The initial budget after 21.e4 was later
  increased to 25.1M completion steps on the same plan.

After **21.Ne1** and **21.h4** the key was to push **21...c4**.
The two lines meet after 22.h4 c3 or 22.Ne1 c3, respectively.
The same proposals for 23.Nf3 and 23.Ng2 could be tried in both
orders. After 21.h4 c4, White also has 22.Na3 Bxa3 and 22.Nb4
Bxb4. In both positions 23.f4 is answered by 23...Ng8 in the
proposals. The bishop's square matters even when the first move
matches.

For the two larger searches, [ne1all.zst](ne1all.zst) and
[h4all.zst](h4all.zst) preserve ordered candidate paths for the
[pilot](../../../../../recovery/strike/ten-g3/pilot/). Each plan
was completed for Black with positive sign, six-piece pruning,
`PILOT_MERGE=first`, `PILOT_DEFER_MISSING=1` and
`PILOT_RESET_DEPTH=14`. The first occurrence of a conflicting
move at a repeated board was retained as a hint. Every accepted
strategy underwent full replay. Different tables or tie breaking
can change the outcome of the search.

| After | Paths | Conflicting occurrences | Completion budget | Calls | Verified states |
|---|---:|---:|---:|---:|---:|
| 21.Ne1 | 2,143 | 49 | 47.6M | 18,457,734 | 5,799,116 |
| 21.h4 | 859 | 16 | 31.2M | 10,338,845 | 2,765,045 |

The 11 CPU strategies alone contained 16,108,433 states when
counted separately. Joining them and 21 shorter proofs, with shared
positions and a single consistent Black policy, produced a strategy
of **6,542,136 states**. The sum double-counts transpositions and
can include branches discarded during assembly.

## Independent replay

From the repository root on Linux with Bash, zstd and the
[week binaries](../../../../../build.sh), run

```sh
d=bench/deterministic/week/alternatives/bc6/joint/retreat/kc5c2
bash "$d/replay.sh" "$WEEK_BIN" new-kc5c2
```

The script replays the two capture orders on moves 12 and 13
and the two sacrifice orders on h3 under the mailbox and bitboard
checkers. It requires agreement on the full [counts](checked.tsv)
for each of those histories. The compressed strategy requires
4,124,652 Black choices. Its maximum height is 200 plies and the
fully unfolded strategy would visit 5,946,528,692,825,684,182,739,339
nodes. Only `strategy.zst` supplies proof moves. No proposal files
or endgame tables are needed for these checks. Reusable inputs
remain in `new-kc5c2/cuts`.
