# Only 32.h5 avoids defeat

**This is a six-piece result inside 25...Kb7.** It does not settle either king reply to 25.Bxf8. The [history](root) starts with 1.c4 c6 and takes the a6 and Ne4 move orders in the [common branch](../shared/). The line after 25.Bxf8 is

```text
25...Kb7 26.Nf4 exf4 27.g3 fxg3 28.Bc5 gxh2
29.Bg1 hxg1=B 30.Rxg1 Ka6 31.Rg6 hxg6

8  . . . . . . . .
7  . . . . . . . .
6  k . . . P . p .
5  . . . . . . . .
4  . . . . . . . P
3  . . . . . . . .
2  P . . K . . . .
1  . . . . . . . .
   a b c d e f g h   White to move
```

The h-pawn decides who captures. After **32.h5** Black must play 32...gxh5. Every other White move lets Black play **32...g5**, forcing White to take that same pawn by 33.hxg5. It is Black's turn with a lone king. In antichess that can be a decisive advantage.

| White's 32nd move | Number of choices | Longest certified continuation after the move |
|---|---:|---:|
| Kc1, Kc2, Kc3, Kd1, Kd3, Ke1, Ke2, Ke3 | 8 | 10 plies |
| a3 or a4 | 2 | 8 plies |
| e7 | 1 | 38 plies |
| h5 | 1 | White can avoid losing indefinitely |

The [eleven Black wins](wins.tsv) include 32...g5 and the forced recapture. Both independent finite-proof verifiers check the moves, repetitions and quiet clock from the initial position. The separate [White policy](white.zst) has 2,007,518 reachable states and 1,338,355 White decisions. Two safety checkers regenerated all 6,166,023 Black moves and agreed that no reachable terminal loses for White. Cycles are permitted in a safety argument. Neither this fact nor a table label proves a win.

## Offline replay

From a Linux checkout, build the tools once. No external table files or GPU are needed for the replay.

```bash
week=bench/deterministic/week
pilot=$week/recovery/strike/ten-g3/pilot
d=$week/calibration-comparison/deep/extension/c6/bc8/follow/king
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/week"
bash "$pilot/build.sh" "$t/pilot"
bash "$pilot/build-policy.sh" "$t/policy"
bash "$d/replay.sh" "$t/week" "$t/pilot/black" "$t/policy" "$t/check"
bash "$d/promotions.sh" "$t/week" "$t/pilot/black" "$t/policy" "$t/all-five"
```

## How the search reached this position

[seed.sh](seed.sh) gives candidate continuations for 25...Kb8 and 25...Kb7. Black's five promotion choices after 29.Bg1 reach the same board after 30.Rxg1. The route generator enumerates the replies under the bishop promotion. The second replay command checks the finite proofs and White policy from all five complete histories. It proposes 31.Rg6 after a king move, 31.h5 after 30...h6, and 31.Rg4 after 30...h5 in the Kb7 line. In the Kb8 line the candidate after 30...h5 uses 31.a4 first. These are plans, with 32 six-man exits across the two histories. Their legal histories can be generated offline.

```bash
bash "$d/seed.sh" "$t/week" "$t/routes"
```

A single breadth-first policy attempt from 25...Kb7 exceeded a 12-million-state limit, with around one million boards still waiting. Splitting the rook sacrifices isolated this endpoint. The [experimental planner](cycles.sh) only builds safety proposals. It permits a return to a prior board as a candidate way to survive and prefers a path to smaller material where available. A candidate may depend on a prior move outside a transposed branch. In trials on 25...Kb7 and 25...Kb8, replaying the resulting choices exposed 471 and 682 uncovered White boards above the four-piece cutoff. All such gaps need further search. No winning search, verifier or earlier certificate uses this extension.

The six-piece endpoint needed only 13,777 candidate expansions and 73 proposed White decisions before completion. The winning branches used the ordinary three-piece handoff. [times.tsv](times.tsv) lists the winning-search index, proposal states, choices and microseconds before completion. For the White policy, completion took 25.70 s and replay took 3.84 s and 4.33 s on a shared GB10 CPU. These selected timings exclude exploratory work.

Optional regeneration requires local antichess tables in `WDL`, including [KPPPvKP and its smaller descendants](https://tablebase.lichess.ovh/tables/antichess/). Coverage can affect the chosen policy. The script compares the output byte for byte and checks all resulting certificates independently.

```bash
bash "$d/regenerate.sh" "$t/pilot" "$t/policy" "$t/rebuilt"
```
