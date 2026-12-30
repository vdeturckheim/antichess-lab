# A White win after 28...Kg8

White wins by **29.Ne2**. The [two histories](sign.tsv) start with
1.c4 Nc6 2.b4. The lines with 8...b5 and 8...c5 both reach this
position after 23.Nc2 Bb4 24.Nxb4 Rb8 25.axb8=K h5 26.g4 hxg4
27.h3 gxh3 28.Rxh3 Kg8.

```
1K4k1/8/8/4p1p1/1N6/4P2R/8/6N1 w - - 1 29
```

The final strategy covers 12,394,868 states, 7,690,730 White decisions
and a maximum of 206 plies. Together with [four earlier proofs](../),
[28...Kf6](../kf6/reunion/) and [28...Kf8](../kf8/), this brings
coverage to seven of ten legal replies to 28.Rxh3. These proofs leave
...Kg7, ...Kg6 and ...g4 open. Several earlier decisions in the opening
also remain unresolved.

## How White answers Black's seven replies

| Black move | White move | Discovery |
|---|---|---|
| 29...Kf7 and 29...Kg7 | 30.Nd4 | Reuse two continuations from 28...Kf6 |
| 29...Kh8 | 30.Rxh8 | Capture the non-royal king |
| 29...Kh7 | 30.Rxh7 | Capture the non-royal king |
| 29...Kf8 | 30.Kc7 | Four-piece plan |
| 29...e4 | 30.Nd4 | Four-piece plan with quiet pawn moves allowed |
| 29...g4 | 30.Nc6 | Split on all replies after two forced captures |

After **29...g4 30.Nc6**, Black must take the rook with 30...gxh3
and White must take the other pawn with 31.Nxe5. After the five king
moves White plays 32.Kc7, except against 31...Kf7 when 32.Nxf7 is
mandatory. The remaining move 31...h2 was the bottleneck.

A restricted pilot that suppressed quiet White pawn moves with at most six pieces left failed after 1,997
slots on 31...h2. A second trial, allowing those moves, exhausted
4.7 million slots. The [separate proof of 32.Nf4](../../../../../../../recovery/strike/ten-g3/pilot/partition/h2/)
resolved this line by dividing the search into smaller jobs. This
illustrates why the pilot's provisional failure cannot decide the game.

The [selected and failed pilots](search.tsv) record the search
restrictions. Nine successful pilots emitted 3,713 path records.
Completing them together with the [shared guide](forest.tsv) took
65.93 seconds and encountered 1,297 disagreements over which White
move to choose. We accepted the first available move on repeated
boards. Merging the nine proposals, two reused continuations and
the 31...h2 strategy encountered another 766 conflicting decisions.
The final independent replays establish that the chosen moves work
under both histories, including the repetition and quiet-move checks.

## Independent replay

Run from the repository root with Bash, C++23, zstd and WEEK_BIN
pointing at the compiled week tools. No tables or GPU are required.
The [decision archive](choices.patch.zst) uses the decompressed
[Kf6 ranks](../kf6/reunion/choices.zst) as a zstd dictionary. The
decoded stream matches the one independently checked on both histories. At zstd level 13
using one thread, dictionary compression reduced the file from
4,123,461 bytes to 2,007,256 bytes.

```bash
week=bench/deterministic/week
d=$week/alternatives/bc6/overlap/ne7/king/h5/kg8
p=$week/recovery/strike/ten-g3/pilot
t=$(mktemp -d)
bash "$d/replay.sh" "$WEEK_BIN" "$t/check"
```

## Reproduce the discovery

The following optional commands use Rust, the [pilot](../../../../../../../recovery/strike/ten-g3/pilot/)
and [hold](../kf6/hold/) builds. Set WDL to the local antichess table
directories. Discovery used WDL pruning through six pieces, with
KNNPvKP.gtbw absent. Adding this file changed the search enough to
exhaust the original 1,250,000 slots in one trial. Different tables
may therefore require different limits. The independent replay above
always uses the recorded White decisions.

```bash
bash "$p/build.sh" "$t/pilot"
bash "$d/../kf6/hold/build.sh" "$t/pilot" "$t/tools"
bash "$d/../kf6/reunion/replay.sh" "$WEEK_BIN" "$t/kf6"
bash "$p/partition/h2/replay.sh" "$t/pilot/white" "$t/h2"
bash "$d/plan.sh" "$t/tools" "$t/plans"
bash "$d/assemble.sh" "$t/tools" "$t/plans" "$t/kf6/1.dag" \
     "$t/h2/joined/parent/1.dag" "$t/check/1.dag" "$t/assembled"
```

The exact discovery run regenerated the nine plans in 6.81 seconds and
produced a byte-identical Kg8 stream in another 102.49 seconds. All [measurements](times.tsv) were taken on a shared GB10
machine. Direct replay times are per verifier and per history, with the
two histories tested concurrently. The timing rows exclude work on the
separately published 31...h2 and 28...Kf6 sources.
