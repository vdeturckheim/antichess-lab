# A White win after 28...Kf8

White wins by **29.Ne2**, the same move as against
[28...Kf6](../kf6/reunion/). The two proofs and the four
[earlier certificates](../README.md) now cover **six of ten Black
replies to 28.Rxh3**. This leaves ...Kg6, ...Kg7, ...Kg8 and ...g4
outside this set of proofs. The result is local to this endgame.

```
1K3k2/8/8/4p1p1/1N6/4P2R/8/6N1 w - - 1 29
```

The strategy has 12,555,580 distinct states and 7,789,286 White choices.
Its longest branch has 208 plies. The [two complete histories](sign.tsv)
start with 1.c4 Nc6 2.b4 and diverge at 8...b5 or 8...c5. Both
reach this position through 23.Nc2 Bb4 24.Nxb4 Rb8 25.axb8=K h5
26.g4 hxg4 27.h3 gxh3 28.Rxh3 Kf8. Both independent verifiers
regenerate the legal moves, check the result at every terminal state,
and reject cycles, repetition and quiet-move draw risks.

## The seven replies to 29.Ne2

| Reply | White choice | How the candidate was found |
|---|---|---|
| 29...Kf7 or ...Kg7 | 30.Nd4 | Extract from the 28...Kf6 strategy |
| 29...Ke7 | 30.Rf3 | Extract from the 28...Kf6 strategy |
| 29...Ke8 | 30.Rf3 | Four-piece pilot and shared guide |
| 29...e4 | 30.Nd4 | Four-piece pilot and shared guide |
| 29...Kg8 | 30.Nd5 | Four-piece pilot and shared guide |
| 29...g4 | 30.Nd5 | Split after the mandatory rook capture |

In the first three cases, the same Black king destinations give us
the same boards as before, with different histories. For the next
three, a single completion process reused its move cache across
the three roots. It cleared the traversal marks each time to ensure
that each proposed stream could stand alone. See the [per-root
counts](forest.tsv).

The last case resisted direct four-piece planning, including a
10.1-million-slot run. A five-piece pilot suggested **30.Nd5 gxh3
31.Kc7**. The capture is forced. A direct attempt to complete an
alternative five-piece plan beginning 30.Kc7 stopped after 7.9 million
guide steps (see the [interrupted runs](limits.tsv)). Instead, we generated a separate four-piece plan for
each of the seven legal answers to 31.Kc7. Four finished using 1.7
million slots per board. For the other three we allowed quiet White
pawn moves again and raised the limit to 6.8 million. Both settings
changed, so the successful retry cannot isolate the effect of either.

Together these plans supplied 2,381 candidate histories. The guide
accepted the first proposed White move at 542 conflicts and completed
a candidate of 2,039,963 states. Merging the seven branches at 29.Ne2
encountered 518 conflicting decisions and took 15.17 seconds. Only
the checked final strategy establishes the win. See the [pilot
measurements](search.tsv) and [replay timings](times.tsv). Unfinished
searches in these data convey no game value.

## Independent replay

Use Bash, C++23, the standard week executables and zstd with
`--patch-from`. Run these commands from the repository root.

```bash
w=bench/deterministic/week
d=$w/alternatives/bc6/overlap/ne7/king/h5/kf8
t=$(mktemp -d)
bash "$d/replay.sh" "$WEEK_BIN" "$t/check"
```

The script uses the [Kf6 archive](../kf6/reunion/choices.zst) only as
the compression dictionary for [the new decisions](choices.patch.zst).
It regenerates both histories and checks the Kf8 moves from scratch.
No tablebase, GPU or external proof database is needed.
WHITE_DAG_BIN may optionally point to existing verify and verifybits
executables.

Storing the Kf8 ranks by themselves took 4,179,971 bytes. Using the
already published Kf6 ranks as a zstd dictionary reduced that to
1,951,424 bytes, saving 53.3 percent. Both were compressed with zstd
level 13 and one thread. The decoded move stream matched the original
byte for byte.

## Regenerate the search

To study discovery, set WDL to your local antichess table directories.
The [pilot](../../../../../../../recovery/strike/ten-g3/pilot/README.md)
and [hold tools](../kf6/hold/) also require Rust. From the same shell,
run the following commands.

```bash
bash "$w/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/../kf6/hold/build.sh" "$t/pilot" "$t/tools"
bash "$d/../kf6/reunion/replay.sh" "$WEEK_BIN" "$t/kf6"
bash "$d/plan.sh" "$t/tools" "$t/plans"
bash "$d/assemble.sh" "$t/pilot" "$t/tools" "$t/plans" "$t/kf6/1.dag" "$t/assembled"
cmp "$t/check/1.dag" "$t/assembled/candidate/1.dag"
```

Plan generation reproduced all selected four-piece approaches byte for
byte in 7.82 seconds. The search logs also include unsuccessful smaller
and alternative probes. The assembly extracts three subtrees from the
decoded Kf6 strategy, finishes the other four using the guide, and checks
the combined result under both original prefixes. The search commands
can produce different strategies if the installed tables or move
ordering differ. The final comparison tests exact reproduction, while
the independent replays test correctness.

Measurements were taken on a shared GB10 machine. Each verification
time is for one history and one verifier. The two histories were tested
concurrently. Search controls used the same machine with variable
background load. The reported runs omit table downloads, compilation
and unsuccessful earlier exploration from the final replay timings.
