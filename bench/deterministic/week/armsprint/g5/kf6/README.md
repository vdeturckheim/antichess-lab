# The last reply to 19.Rxb1

**White wins after 19...Kf6 with 20.e4.** Both independent checkers accepted the strategy from the complete 14.Ke3 and 14.Ke1 histories. This fills the last gap in the [ten-reply checkpoint](../ten/).

```text
19...Kf6

8  . . . . . . . .
7  p . p . . p . .
6  . . P . . k . .
5  . . . . . . . .
4  P . . . . . . .
3  . . . . . . . .
2  . P . . P . . .
1  . R . . . . N .
   a b c d e f g h
White to move
```

The e-pawn move gives White a choice of rook placements on the next turn. For example, against 20...Kg5 the proof uses **21.Re1**. On 20...Kg6 it uses **21.Rd1** instead. Every Black choice after 20.e4 occurs in the strategy.

| Black move | White answer | How the plan was found |
|---|---|---|
| a5 | b4 | Separate four-piece pilot |
| a6 | Rd1 | Reused [19...a6 20.Rd1 Kf6 21.e4](../a6/) after reversing the move order |
| Ke5, Ke6, Ke7 | Rd1 | Separate pilots for each reply |
| Kf5 | exf5 | Forced capture |
| Kg5 | Re1 | 132,769,344 slots used |
| Kg6 | Rd1 | Split the eleven Black replies and reuse moves across positions |
| Kg7 | Rd1 | Replayed a continuation discovered through a longer rook route |

## Why switch from 20.Rd1?

After [19...a6](../a6/), [19...Ke8](../ke8/) and [19...Kf8](../kf8/), 20.Rd1 works. It was also a good initial candidate against ...Kf6. The problem was the cost of finishing it. Two runs reached 89 million steps. A third produced 19,970,908 states with 32 deferred choices. The [conversion experiment](../exits/) examined a difficult five-piece exit in the same variation. No failure establishes the value of 20.Rd1.

The first 20.e4 proposal also exhausted its 43-million-step limit. We divided the work after 20.e4, used four-piece exits and combined the resulting histories before rebuilding from 19...Kf6. Two versions passed. Only the smaller version is required for [the joined strategy](../rd8/).

| Version | Alternative after ...a6 | States | Decisions | Completion | Both checks |
|---|---|---:|---:|---:|---:|
| ealt | 21.e5 | 11,149,548 | 6,840,005 | 61.48 s | 18.58 s |
| efinal | 21.Rd1 | 9,734,304 | 5,971,516 | 34.32 s | 19.81 s |

Both reach 196 plies from this root. The runs also used different donors and shared hardware. The times exclude pilot generation and donor preparation. They cannot measure the isolated effect of changing one White move. The selected 104,771-row draft contained 111,907 conflicting choice occurrences. We kept the first proposed move per position, used the [19...Ke6 stream](../rc8/extra/) to suggest missing moves and required a fresh terminal replay.

[Primary pilot records](inputs.tsv) list batch and suffix from 19.Rxb1, proof and disproof numbers, expansions, used slots, reuses, probes, hits, wall and user seconds, peak KiB and exit status. [Partner records](partners.tsv) give full history, program, color, sign, exit size, slot cap, profile and scale before those counters, plus plan row count. [Completion rows](times.tsv) give trial, wall and user seconds, peak KiB, exit status, then diagnostics or guide steps, plan entries, states, decisions, internal microseconds and the two timing groups.

## Replay and regeneration

Start from the repository root on Linux with the [weekly dependencies](../ten/). No endgame tables are needed to replay the [compressed proof](win.zst). Replaying both complete histories took [35.75 seconds](replay.time).

```bash
w=bench/deterministic/week
g=$w/armsprint/g5
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$g/kf6/replay.sh" "$t/white" "$t/kf6"
```

For a search repeat, set WDL to local antichess table directories and run the commands below. This starts at the [assembled draft](plan.zst). Its output depends on which tables are installed. On the original worker a second run reproduced all 5,971,516 decisions byte for byte.

```bash
p=$w/recovery/strike/ten-g3/pilot
PILOT_CACHE=1 bash "$p/build.sh" "$t/pilot"
bash "$g/kf6/finish.sh" "$t/pilot/finish-small" "$t/white" "$t/search"
```
