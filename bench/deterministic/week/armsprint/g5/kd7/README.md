# A forced king promotion after 15...Kd7

Follow the [15.Kxd2 line](../rd8/) through either 14.Ke3 or 14.Ke1. Black plays **15...Kd7** instead of ...Rd8. White must capture the king with 16.cxd7. Black has 16 legal replies. This study verifies White wins against six. **Ten remain open here.**

| Black move | Winning White move | Distinct states in large strategy |
|---|---|---:|
| 16...Rb8 | 17.b3 | small tree |
| 16...Rd8 | 17.Ra3 | small tree |
| 16...Rh8 | 17.Nh3 | small tree |
| 16...a5 | 17.dxc8=B | 2,966,967 |
| 16...c5 | 17.dxc8=N | 2,963,236 |
| 16...g4 | 17.dxc8=K | 4,150,011 |

After each of the nine pawn pushes, White must capture the rook and promote. Black wins against all 18 queen and rook promotions. After ...g4 both minor pieces also lose, so **only promotion to a king wins**. After ...f5 only the king remains unrefuted. Its outcome is unknown.

## Replay both histories

Run on Linux with GNU tools, Bash, C++23, SQLite and zstd development packages and the zstd CLI.

```bash
w=bench/deterministic/week
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$w/armsprint/g5/kd7/replay.sh" "$t/week" "$t/white" "$t/replay"
```

The output per pawn push counts Black wins, White wins and unresolved promotions. The script regenerates legal moves and checks the small trees and three compressed strategies with separate array and bitboard implementations. The sign in wins.tsv is relative to Black to move. The small trees in trees.zst carry their own winning side.

## Search record

The direct pilot after 15.Kxd2 used 31 million slots per remaining reply. Splitting at the forced capture allowed a screen of 16 replies and 45 promotions (screen.csv). We tried White plans with a four-piece cutoff and 23.1 million slots for king promotions or 12.7 million for the remaining minors (pilot.tsv). Completion used six-piece endgames and the nearby [Rd8 strategy](../rd8/) as a donor. The plans are archived for inspection. Replay requires neither the donor nor the endgames.

In finish.tsv each suffix precedes the native completion counters and three GNU time records for completion, array verification and bitboard verification. Each record gives elapsed seconds, user seconds, peak RSS in KiB and exit status. replay.time measures the combined offline check including decoder compilation. No timing here estimates the cost of solving 1.c4.
