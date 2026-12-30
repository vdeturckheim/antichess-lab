# A different promotion on each rook

After the [13.Nxh3 gap](../residual), White can beat **13...Kd7**.
The other six wins confirmed at this position are against 13...a5,
...Rb8, ...d5, ...e5, ...f5 and ...Bg7. [Seven Black moves](open)
remain unresolved here. This does not settle 13.Nxh3 or the opening.

## The tactical difference

After 13...Kd7 14.cxd7, all 15 Black replies must be covered.

| Black | Checked continuation | Outcome |
|---|---|---|
| 14...Rc8 | 15.dxc8=N | White wins, [previous proof](../whn2.sign) |
| 14...Re8 | 15.dxe8=N d5 | Black wins by stalemate |
| 14...Re8 | 15.dxe8=Q | White wins, [new graph](queen.sign) |
| 14...h5 | 15.d8=Q Rxd8 16.Kf3 h4 17.Kg3 | White wins after 14...h5 |

The tempting shortcut is to reuse the knight promotion. In the earlier
c8 proposal, 2,100 of 2,105 candidate histories continued with Nxd6.
From e8, many of those moves reach identical positions. But **15...d5**
removes the target from d6. White now has only one legal capture.

**16.Nxc7 f6 17.Nxd5 e6 18.Nxf6 h5 19.Nxh5 Bg7 20.Nxg7 a5
21.Nxe6**. The last black pawn on a5 is blocked by the white pawn
on a4. Black has no legal move and wins. Every White choice in this
12-ply counterexample is forced. The [13-node trap](trap.zst) is a separate
Black win, excluded from the White strategy.

The queen promotion succeeds against every Black defense. The new
proof has 5,271,914 distinct states, 3,271,171 White decisions and a
maximum continuation of 203 plies after 15.dxe8=Q.

Joining the knight and queen graphs with the remaining 13 replies
yields **6,455,294 distinct states, 4,015,460 decisions and a longest
line of 206 plies** from 13...Kd7. The two separate promotion graphs
alone have 9,751,917 states in total. Replaying the combined strategy
matters because different incoming histories can select different
moves at a shared position.

## Verification

From the repository root on Linux with C++23, SQLite and zstd,

```sh
week=bench/deterministic/week
d=$week/armsprint/bh3/nxh3
t=$(mktemp -d)
bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white" "$t/out"
```

The script replays the six short White strategies, the 13 smaller
continuations of 14.cxd7, and the separate Black counterexample.
It decodes the previous knight graph and the new queen graph, joins
them with the 13 other replies and checks the result from the
complete history through 13...Kd7. Array and bitboard verifiers must
agree. The [combined signature](root.sign) gives the UCI history,
result for the side to move, expanded size, states, decisions and
maximum depth. The verifier never queries tablebases.

## Repeating the search

Use the [pilot build](../../../recovery/strike/ten-g3/pilot/) for the
queen result, with the local table path in `WDL` and the pilot
directory in `pilot_bin`.

```sh
export PILOT_SIDE=white PILOT_SIGN=-1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1
p=$week/recovery/strike/ten-g3/pilot
bash "$p/run.sh" "$pilot_bin" "$(cut -f1 "$d/queen.sign")" "$t/queen" 4 28100000 48000000 16 4
```

The search expanded 9,419,210 nodes to reach a four-piece proposal
with 2,738 terminal histories. Completion took 27,702,427 guide steps.
[Measurements](measurements.tsv) separate the pilot, completion and
two checks. The earlier knight proposal and this one depend on which
tables the search can read. [Replay time](replay.time) reports
elapsed seconds, user seconds and peak RSS in KiB with prebuilt
week binaries.

The [CPU screen](probes.tsv) gives batch, target, slots, profile,
scale, split height, history, expansions, slots used, retained proofs,
gaps and seconds. Repeat a row using
`"$t/bin/jobs/split" "$history" "$side" "$slots" "$profile" "$scale" "$height" "$t/open"`.
The first screen provided 9 of the 15 replies after 14.cxd7. The
second recovered 14...a6, ...c6 and ...e6. For 14...h5 the search
covered the one remaining continuation after 17.Kg3. The last two
rook moves required the larger graphs. No numeric search bound
alone counts as a proof.
