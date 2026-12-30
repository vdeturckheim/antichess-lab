# Two defenses against the last 30.Ra1

In [the 1.c4 c6 line](../rf4/), **29.Kc2 Ng5** leaves only **30.Ra1** open. Both rook moves to the middle files win against 17 of 18 replies. The rook can offer itself directly underneath its attacker in each case. Neither defense is complete.

| Black defense | Sole unresolved reply | Black wins after the forced recapture | Unresolved White moves |
|---|---|---:|---|
| [30...Re4](../) | 31.Re1 Rxe1 | 8/11 | 32.Kb2, Kb3, h6 |
| 30...Rf4 | 31.Rf1 Rxf1 | 5/11 | 32.a4, Kb2, Kb3, Kc3, Kd2, h6 |

```text
After 31...Rxe1                After 31...Rxf1

8  . . k . . . . .             8  . . k . . . . .
7  . . . . p p . .             7  . . . . p p . .
6  . . . . . . . .             6  . . . . . . . .
5  . . . . . . n P             5  . . . . . . n P
4  . . . . . . . .             4  . . . . . . . .
3  . . . . . . p .             3  . . . . . . p .
2  P . K . . . . .             2  P . K . . . . .
1  . . . . r . . .             1  . . . . . r . .
   a b c d e f g h                a b c d e f g h
   White to move                  White to move
```

The f-file branch gained **32.a3 Ne6** by reusing the earlier **30.a3 Ne6 31.Ra1 Rf4 32.Rf1 Rxf1** plan. The quiet clocks differ by a ply. Completion and both independent checks took 1.21 seconds, certifying a Black win in 68,379 states. The [other king moves](leaf.tsv) were searched individually.

After **31...Rxe1**, [three deeper runs](extra.tsv) proved **32.a3 Ne4**, **32.a4 g2** and **32.Kc3 Ne6**. The second used 203,510,834 slots, with 186,914,308 expansions. Its 56,730-state strategy completed and passed both checks in 1.32 seconds after 28.17 seconds of search.

The [gaps](gaps) are exact histories. A six-piece proposal for the entire e-file route reached a 28.2 million step cap and another 19.4 million on resumption. The larger five-piece experiment starting at **29...Ng5** also reached step limits of 43.5 million and 18.9 million. These remain incomplete searches. Only finished certificates are included.

## Offline verification

The two verifiers replay the seventeen f-file wins and the thirteen completed continuations independently. Both checkers use the original histories without tables. The e-file starting coverage belongs to [the earlier package](../).

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks/ra1
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/replay.sh" "$t/week" "$t/replay"
```

The optional [discovery script](discover.sh) records the separate search commands. For these, set `WDL` to colon-separated absolute directories containing compatible local antichess tables. Timing samples are individual runs on a shared GB10.

```bash
p=$w/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
bash "$w/alternatives/d5/build.sh" "$t/week/jobs" "$t/tools"
bash "$d/discover.sh" "$p" "$t/pilot" "$t/tools/split" "$t/search"
```
