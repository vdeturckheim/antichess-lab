# A king move answers 28...Kg7

White wins by **29.Kc7**. After 28...Kf6, 28...Kf8 and 28...Kg8,
our checked line starts with 29.Ne2. Here the alternative king move
gave us an opportunity to block the two e-pawns and sacrifice the
rook to get down to six pieces.

```
1K6/6k1/8/4p1p1/1N6/4P2R/8/6N1 w - - 1 29
```

The [two starting histories](sign.tsv) diverge at 8...b5 and 8...c5.
Both include 23.Nc2 Bb4 24.Nxb4 Rb8 25.axb8=K h5 26.g4 hxg4
27.h3 gxh3 28.Rxh3 Kg7. This result brings the count of covered
replies to 28.Rxh3 to eight out of ten, counting [earlier proofs](../)
and [Kf6](../kf6/reunion/), [Kf8](../kf8/) and [Kg8](../kg8/).
The number applies only to this position.

## A tactical shortcut

For **29...g4**, White plays **30.e4**. Black must take the rook
with 30...gxh3 and White must play 31.Nxh3. The e-pawns block
one another, leaving Black eight king moves.

```
8/2K3k1/8/4p3/1N2P3/7N/8/8 b - - 0 31
```

We found this entry by scanning legal histories ending in ...g4,
...gxh3 and Nxh3 and checking the resulting six-piece positions.
The position above had a favorable WDL result. The table guided the
search only. The final move stream includes the full strategy to
terminal positions and can be verified without table files.

Five of the eight continuations failed to yield a four-piece plan
with 1.29 million slots per reply. At a five-piece cutoff and
2.5 million slots, four still had no plan. We bypassed this search
and used the WDL and DTZ guide directly from the six-piece position.
Recovering the recorded choices after budget exhaustion and adding
missing tables reduced the last eight unresolved positions to zero.
All eight had material KNNPvN.

Two other moves, **29...Kf6 and 29...Kg6**, used
[separately archived choices](../../../../../../../recovery/strike/ten-g3/pilot/partition/kc7/).
For the other seven moves a four-piece pilot found 316 path records.
The [shared guide](forest.tsv) completed these in 42.27 seconds. See
[pilot budgets and outcomes](pilots.tsv). A failed pilot says nothing
conclusive about the outcome.

## Why a raw strategy was insufficient

The initial merge covered 32,275,787 states. Its replay exposed a
quiet-move draw risk. Replacing selected moves with shorter paths
already in the strategy changed 2,061 choices. The next scan found a
single position whose longest quiet path still reached 100 plies,
with 75 affected states including ancestors. A new bounded search
changed four more choices. The checked strategy has 27,168,225
states, 16,468,206 White decisions and a maximum length of 254 plies.

A [separate verified alternative](sidestep/sign.tsv) shows where a
different choice can make the difference. In the following position
White can play **46.Nc1**.

```
8/8/8/8/B1K5/1N6/5pk1/8 w - - 0 46
```

The earlier strategy played 46.Nd4 Kf3 47.Nxf3 f1=K. At this point
its continuation reached the quiet limit. The Nc1 alternative has
161,599 checked states. It demonstrates one way to avoid the problem.
The parent archive uses the smaller result of the four-choice repair.
Neither the quiet warning nor the replacement establishes the game
value of 46.Nd4 in isolation.

## Reproduce the checks

Run from the repository root with Bash, zstd, C++23 and the week
binaries in WEEK_BIN. Set WHITE_DAG_BIN to the compiled White DAG
verifiers if they are outside the default directory.

```bash
w=bench/deterministic/week
d=$w/alternatives/bc6/overlap/ne7/king/h5/kg7
t=$(mktemp -d)
bash "$d/replay.sh" "$WEEK_BIN" "$t/check"
bash "$d/sidestep/replay.sh" "${WHITE_DAG_BIN:-$WEEK_BIN/white}" "$t/side"
```

The compressed decision ranks occupy 8,507,824 bytes. Both independent
replays use the full move history, legal moves and terminal outcomes.
They reject circular proofs, repetitions and quiet draw risks. The
[measurements](times.tsv) are from a shared GB10 system with concurrent
workloads. Timing rows for search stages exclude table transfers.
## Search settings

The [pilot and completion tools](../../../../../../../recovery/strike/ten-g3/pilot/)
used White as the target throughout. Set `PILOT_SIDE=white`,
`PILOT_SIGN=1`, `WDL_PIECES=6` and `PILOT_PRUNE=6`. WDL points
to local antichess tables, including KNNPvKP WDL and DTZ. The table
collection changed during discovery. Different installations can
produce different strategies. Exact checking uses the recorded choices
and requires no tables.

The first seven rows in [pilots.tsv](pilots.tsv) give the input order
for the [restricted pilot](../kf6/hold/) and the guide. Each used
`SLOW_PAWNS=1`, four-piece exits, 2,270,000 slots, profile 14 and scale
6. Concatenate the path files in this order and feed the seven starting
histories to `forest` on standard input. The root is the first key
in [sign.tsv](sign.tsv) followed by `b8c7`. Use a shared budget of
11,500,000 steps and `PILOT_MERGE=first`. The other pilot rows record
attempts to bypass the more expensive six-piece search.

For 29...g4, run `finish` with the root ending in `b8c7g5g4` and
[entry](entry) as the sole plan record. Use `PILOT_DEFER_MISSING=1`
and `PILOT_MERGE=first` for all completion stages. The following
sequence records our actual checkpoints.

| Stage | Budget | Input to the next stage |
|---|---:|---|
| guided | 23,900,000 | 5,173,186 records via PILOT_RESUME_PREFIX |
| resume | 71,000,000 | 16,872,208 records via PILOT_RESUME_PREFIX |
| rr | 112,000,000 | Complete traversal with eight unresolved records via PILOT_RESUME_MOVES |
| fix | 39,600,000 | Complete candidate |

We used `finish-small` from rr onward. The resume stage preserved
previous decisions, including incomplete ones. At rr, extra WDL
tables NNPvKB, NNPvKN and NNPvKK covered most remaining promotions.
At fix we added KNNPvN WDL and DTZ.

Merge the seven streams first, then [Kf6 and Kg6](../../../../../../../recovery/strike/ten-g3/pilot/partition/kc7/),
then the 29...g4 candidate. Use `merge` from the hold tools, rooted
immediately after 28...Kg7. In the two final `finish-small` passes,
the only plan record is that root itself. Use `PILOT_RESUME_MOVES`
to read the immediately preceding stream each time.

| Pass | Additional settings | Budget |
|---|---|---:|
| heal | PILOT_GRAFT=96 | 18,100,000 |
| fresh | PILOT_REPLAN=1 PILOT_REPLAN_QUIET=99 PILOT_RESET_DEPTH=14 | 12,000,000 |

In [times.tsv](times.tsv), exit 2 on guided and resume indicates a
budget stop. Exit 3 on rr records the unfinished traversal. Exit 1
on pair.1.verify and heal.1.verify records quiet-draw rejection.
The row named public times the complete archive replay with the
independent accelerated bitboard verifier and the array verifier.
