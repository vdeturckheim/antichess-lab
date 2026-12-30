# A rook offer refutes 9.Qc2 against both h-pawn pushes

The [starting history](root) is **1.c4 b5 2.cxb5 d6 3.b6 cxb6
4.g4 Bxg4 5.f3 Bxf3 6.Nxf3 g5 7.Nxg5**. Both 7...h5 and 7...h6
force 8.Nxf7 Kxf7. White has 19 legal ninth moves in each position.

| Black move | White ninth moves with checked Black wins | Still open in this package |
|---|---:|---|
| 7...h5 | 15 | 9.b4, Kf2, Rg1, h3 |
| 7...h6 | 9 | 9.Na3, Nc3, b3, b4, Qb3, d3, d4, Kf2, Rg1, h3 |

Neither pawn push has an established outcome here. The [open list](open)
counts moves at this one decision. It says nothing about the fraction
of work remaining on 1.c4.

## Why the same sacrifice works

Against 9.Qc2, **9...Rh7** offers the rook on the c2–h7 diagonal in
both positions. The earlier White-directed screen left eight replies
unresolved on each side. Searching those replies for Black instead
uncovered several decisive answers. After 7...h5, Black also wins
with 9...Qc7 and 9...Qc8. White wins after 9...Nd7 or 9...Nh6.
These five outcomes have their own [signatures](tactics.sign).
The signature is relative to the side to move, White on move ten.

After 7...h6 the more expensive 9...Rh7 proof includes the line

```text
10.Qxh7 e6 11.Qxg8 Kxg8 12.d3 Qh4 13.Bxh6 Qxe1
14.Bxf8 Kxf8 15.Nd2 Qxd2 16.h4 Qxb2 17.Rh3 Qxa2
18.Rxa2 a5 19.Rxa5 Rxa5 20.Bg2 d5 21.Bxd5
```

Both kings are ordinary pieces throughout. Black can give up the
queen to clear the a-file. A search for three-piece exits at 21.Bxd5
found 806,786 expansions sufficient for the proposal. The explicit
completion then used 182,226 steps. The resulting proof from 9.Qc2
includes all White responses, with **113,719 states, 60,309 decisions
and 118 plies**. The corresponding 9...Rh7 proof after 7...h5 is a
9,090-node tree. Each starting history received a separate replay.

## Other sacrifices

After 7...h5 9.b3, Black wins via 9...h4. One critical line gives
away the king with 10.Rg1 Kg6 11.Rxg6 Rh7 12.Rxd6 exd6.
The same attempt against 9.b4 has [unproved continuations](pending).

After 7...h5 9.h3 Nh6 10.Rg1 Bg7 11.Rxg7 Kxg7, **12.d4 loses**
and 12.d3 is unresolved. The chosen line after 12.d3 is
12...Qc8 13.Bxh6 Kxh6 14.Qc1 Qxh3 15.Qxh6 Rxh6 16.Bh3 Nd7
17.Bxd7. The next Black decision remains a gap. The 12.d4
certificate stands on its own.

## Replay

From the repository root on Linux with C++23, SQLite and zstd,

```sh
week=bench/deterministic/week
d=$week/bishop/lab/hpawn
t=$(mktemp -d)
bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/result"
```

No third-party tables are needed. The script regenerates both forced
lines and their legal ninth moves. It verifies 22 short Black wins,
the five separate tactical controls and the [graph proofs](graphs.sign)
with independent array and bitboard checkers. Each graph row is the
opening history, side-to-move result, expanded tree size, distinct
states, decisions and height. The first two rows are wins after
9.b3 and 9.Qc2. The others are deeper subproofs.

For 9.b4 and 9.h3 the script also verifies 439 supporting trees
totaling 389,220 nodes. It combines these with selected moves in
[reach](reach) and the checked graphs, then compares the exact list
of unproved decisions with [pending](pending). A move suggestion
cannot certify a leaf. [Replay timing](replay.time) is elapsed
seconds, user seconds and peak KiB with prebuilt week tools.

## Search records

The [native probes](cpu.tsv) include unsuccessful attempts in both
directions. To rerun a row use
`"$t/bin/jobs/split" "$history" "$target" "$budget" "$profile" "$scale" "$height" "$t/holes"`.
The [GPU trace](trace.tsv) records batch, history, proof and
disproof numbers, expansions, result and budget. [Batch timings](gpu.tsv)
come from small counter128 requests against an existing resident
worker. The 68 accepted GPU results include intermediate positions.
The CPU and GPU workloads differed. These data do not provide a
speedup estimate.

To repeat the key guided search with local antichess tables in
`WDL` and the [pilot tools](../../../recovery/strike/ten-g3/pilot/)
in `bin`, run

```sh
export PILOT_SIDE=black PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1
key=$(cut -d' ' -f1 "$d/guide.tsv")
"$bin/pilot" "$key" 3 14300000 14 5 >"$t/plan"
"$bin/finish" "$key" "$t/plan" 24300000 "$t/end"
```

[Guided measurements](guide.tsv) include the request, pilot counters
and time, completion counters and time for 21.Bxd5. The
[additional probes](pilots.tsv) include failures at the remaining
decisions. Table coverage affects search. A numeric zero or a
search limit contributes no result without independent replay.
