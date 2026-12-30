# White can avoid defeat after 11...g5

**12.Rxe7 prevents a Black win.** The safety certificate covers all
three Black recaptures. This rules out 11...g5 as a winning Black
strategy after 11.Bxb2 in this line. White might win or draw.
Other Black moves and the 6.Nc3 parent remain open in this study.

```text
1.c4 Nc6 2.Qa4 d5 3.Qxc6 bxc6 4.cxd5 Qxd5 5.g4 Bxg4
6.Nc3 Qxa2 7.Rxa2 Bxe2 8.Kxe2 Rd8 9.Rxa7 Rxd2
10.Rxc7 Rxb2 11.Bxb2 g5 12.Rxe7

4kbnr/4Rp1p/2p5/6p1/8/2N5/1B2KP1P/5BNR b - - 0 12
```

| Black response | White policy | Zero-based UCI index |
|---|---|---:|
| 12...Kxe7 | 13.Ke3 | 14 |
| 12...Bxe7 | 13.h4 | 23 |
| 12...Nxe7 | 13.h4 | 23 |

The [previous sample](../) proved a Black win after 12...Nxe7
13.f4 gxf4 14.Ke3. Here White chooses 13.h4 instead. The result
does not depend on giving a verdict to all earlier sampled gaps.

## Independent checks

The [mailbox and bitboard checkers](../../strike/nxh3/kd8/) both
read the entire strategy. It selects one legal White move at each
new White decision and covers every Black response. They reached
38,083,506 states up to the stated symmetries, 25,752,340 White
choices, 142,193,407 Black moves and 700,270 White-winning terminals.
Neither checker uses tables. A repeated position or a clock draw is
compatible with the safety claim. No reachable terminal is a Black win.

The same policy applies after reversing the order of the two captures
on moves three and four, or playing 6...Bxe2 7.Kxe2 Qxa2 8.Rxa2, or
both. The [prefix comparison](orders.cpp) independently reconstructs
each complete history with both rule engines. They reach the same
position and quiet clock after 12.Rxe7. The common policy is checked
once per engine from the first history.

Run from the repository root on Linux using C++23, Bash and zstd.

```bash
d=bench/deterministic/week/recovery/qa4-nc3/second
t=$(mktemp -d)
bash "$d/replay.sh" "$t/check"
```

## How the strategy was found

With the [pilot](../../strike/ten-g3/pilot/) and local WDL files,
set PILOT_SIDE=white, PILOT_SIGN=-1, PILOT_PRUNE=6 and WDL_PIECES=6.
The policy seed used four-piece exits, 18,000,000 slots, profile 14
and scale 4. The proposal generator used weight 8 and a final
45,000,000-state budget. The [seed log](seed.log) records 28,764
suggested moves. Every state requires replay even when a table
suggests a safe continuation.

The run was checkpointed twice, first at a 1,500,000-state budget,
then under a 169-second time limit. The final pass resumed from the
saved byte prefix and [visited](proposal.log) 37,390,611 states.
The generator skips enqueuing positions with no White pieces. Both
checkers include those terminal positions. The [timings](times.tsv)
are per process on one low-priority GB10 CPU thread. The interrupted
169-second pass has no final timing row. The final generation pass
took 484.17 seconds. Mailbox replay took 111.29 seconds and bitboard
replay 88.52 seconds.
