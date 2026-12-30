# 19.Kc5 after the b1 retreat

Both routes to [19.Na3](../na3/) also allow 19.Kc5, but the
knight stays on different squares. This certificate covers the
**17.Nb1** branch. There Black wins by **19...dxc5**.

```text
1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5 9.Kc3 Qc7 10.Na3 Qxh2
11.Rxh2 d5 12.Rxh7 Rxh7 13.cxd5 c4 14.Kxc4 Rh3
15.Nxh3 Bxh3 16.gxh3 Kd8 17.Nb1 Nh6 18.d6 exd6 19.Kc5

3k1b2/1p3pp1/3p3n/2K5/8/4P2P/5P2/1N3B2 b - - 1 19
```

The king can be captured in antichess. After 19...dxc5 there
are 13 legal White moves. The GPU scout found Black certificates
for 12 of them. The last one is **20.Ba6 bxa6**, leaving seven
legal replies. The scout covered five. CPU searches proved **21.h4**
and **21.Nc3**. The preceding [archive](../), [19.Na3](../na3/)
and this certificate now rule out **16 of 18** White moves after
17.Nb1 Nh6 18.d6 exd6. **19.Kb4** and **19.Kd3** are still open
in that count. The other White replies to 17...Nh6 need separate work.

## Why 21.Nc3 benefited from a restart

[GPU measurements](gpu.tsv) cover batches for both knight retreats.
[CPU requests](request.tsv) record the initial searches specific to
this line. The [pilot](../../../../../recovery/strike/ten-g3/pilot/)
targeted Black with positive sign and six-piece pruning. For 21.Nc3
the initial 9.4M completion budget ran out. On the same seed, with
`PILOT_DEFER_MISSING=1`, `PILOT_RESET_DEPTH=14` and a 23.1M budget,
the generator visited 4,738,980 states and deferred a single
Black choice in 15,493,590 steps. A new pass using
`PILOT_RESUME_MOVES` on that unfinished move stream and
`PILOT_RESET_DEPTH=48` filled the gap in 6,212 completion calls.
Both checkers then accepted the result. At depth 14 the completion
finished within the budget but left a gap in the
proposed strategy.

## Replay

From the repository root on Linux with Bash, zstd and the
[week binaries](../../../../../build.sh), run

```sh
d=bench/deterministic/week/alternatives/bc6/joint/retreat/kc5
bash "$d/replay.sh" "$WEEK_BIN" new-kc5
```

The mailbox and bitboard checkers separately replay the strategy
under both orders of the captures on moves 12 and 13 and both
orders of the sacrifices on h3. Each of the four replays must match
[the checked counts](checked.tsv) for its own move history.
There are 4,740,167 states, 2,938,890 Black choices and a maximum
height of 176 plies. The fully expanded strategy would visit
251,615,426,625,717,683,166 nodes. Replaying this certificate
requires no endgame tables. The four streams and their manifest
remain in `new-kc5/cuts`.
