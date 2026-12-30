# A long proof after 16...Nh6 and a short alternative

Start from the [first move order](../) through **11...e5 12.Na3 Qg5 13.g3 Qxe3 14.fxe3 d6 15.Nh3 c4 16.Bxc4**. White now beats **14 of 15** Black moves here. The remaining move is [16...Ne7](../ne7/), where only **18.Ng1** escapes a known refutation after 17.Bxf7 Kxf7. This count describes a single position reached via 8...b5. Neither 14...d6 nor 1.c4 is settled.

We focused on **16...Nh6**, which forces White to take on f7.

| Black's choice after 17.Bxf7 | White's answer | Distinct states checked |
|---|---|---:|
| 17...Kxf7 | 18.g4 | 30 |
| 17...Nxf7 | 18.Ng5 forces ...Nxg5, then 19.a7 | 33,271,600 after ...Nxg5 |

The expensive recapture required a repair to the strategy. An initial depth-first proof-number search stopped at five pieces and supplied [15,876 proposed continuations](plan.zst). The first completion pass exhausted 82.5 million steps. We resumed after adding missing endgame files. Two decisions were missing, one of them on a cycle.

Reconsidering 12 positions changed two moves and filled both gaps. **The checker rejected that strategy.** It allowed a sequence of 100 plies without a capture or pawn move. The [repair](../../../../recovery/strike/ten-g3/pilot/RESUME.md) scanned 1,867 positions, changed 133 moves and avoided every flagged branch reachable from the root. It left 564 flagged positions outside the revised strategy. Both independent verifiers then accepted the [entire continuation after 18...Nxg5](verify.tsv).

Both engines also accepted the [combined result after 16...Nh6](joined.tsv), with 33,271,634 states, 20,321,340 choices and 254 plies in the longest line. The [array replay](joined-array.time) took 41.51 seconds, the [bitboard replay](joined-bits.time) 185.26 seconds.

**16...Kd8** also loses, with **17.Bxf7** again. The [proof](kd8.tsv) covers 3,730,993 states. We recovered this win by completing a [previously saved plan](kd8-plan.zst) using another worker's local tables. The [measurement](kd8.time) gives completion counters followed by three time triples for completion and the two checkers. The [original pilot](kd8.pilot) uses the same fields as the 18...Nxg5 pilot.

The [other replies](others.sh) include that win, six additional CPU strategies and six wins from CUDA. The script checks each of the 13 and compares the union, 16...Nh6 and 16...Ne7 against the complete list. Run both scripts for all 14 wins.

## Reproduce

Use the [week binaries](../../../../) and the [White strategy build](../../../../recovery/pawn/nh4/). On Linux with GNU time and zstd, run

```bash
week=bench/deterministic/week
p=$week/alternatives/bc6/overlap/nh6
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$p/replay.sh" "$t/bin" "$t/white" "$t/knight"
cmp "$t/knight/verify.tsv" "$p/joined.tsv"
bash "$p/others.sh" "$t/bin" "$t/white" "$t/others"
```

The [main replay](replay.sh) checks the legal captures after 16...Nh6, 17.Bxf7 and 18.Ng5. It inserts the compulsory move and the knight sacrifice, using the two standalone streams in legal reply order. Two independent implementations then consume the combined strategy from the full history. They reject missing replies, incorrect results, cycles and quiet draw risks. The replay needs no GPU or table files.

## Measurements

The [pilot request and metrics](pilot.tsv) contain the first 16 [discovery fields](../#discovery-records), then wall seconds and peak KiB. The [completion log](stages) records the initial interrupted run, prefix recovery, replanning and grafting. Each timing triple gives elapsed seconds, peak KiB and exit status on a shared GB10. A completed pass gives steps, table plans, states, White decisions and microseconds. The first three attempts used a development build. The final pass used the compact index, a 99-ply repair limit and the saved moves from the rejected candidate. Repair took 48.64 seconds, followed by 44.33 and 180.11 seconds to check the resulting child strategy. Search costs exclude preparation of endgame files. Missing table diagnostics are omitted. Different local tables may yield different plans.

The [short recapture](king.tsv) has its own [pilot record](king.pilot). The remaining [CUDA scores](family16/scout.tsv) and [CPU pilots](family16/pilots.tsv) use the [earlier field descriptions](../#discovery-records). Each result concerns this particular history. No opening-level result or relative hardware speedup follows.
