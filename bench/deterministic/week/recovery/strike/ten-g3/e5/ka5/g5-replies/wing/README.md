# Both sides of 19...a5, 19...a6 and 19...g6

After 19.g5 a5 20.Kxa5, **20...Rb8 is the only reply without
a White win in this snapshot**. White can answer 20...Rd2 with
21.Bxd2. The [certificate](rd2.zst) has 85,130 states and 49,661
White choices, with longest continuation 106 plies. Unfolding it
would visit 38,262,006,950,728 nodes. The same moves pass two
independent replays for each of three opening histories.

The other side of this dispute is substantial. Black can defeat 19
of 23 White moves after 20...Rb8. Four remain open here. The table
counts direct children with a verified win for the named side.
It gives no outcome for any of the three original moves.

| Parent after 19.g5 | Winner in those children | Checked | Legal |
|---|---|---:|---:|
| a5 20.Kxa5 | White | 23 | 24 |
| a5 20.Kxa5 Rb8 | Black | 19 | 23 |
| a6 | Black | 14 | 24 |
| g6 | Black | 17 | 23 |
| g6 20.c5 | White | 16 | 23 |
| a5 20.Kxa5 Rb8 21.Kb5 Rxb5 22.cxb5 Ng6 | Black | 14 | 17 |

The [move-order transfer](transfer/) covers 16 of 17 White replies under two different histories. After the forced captures in the last line, 17 of 22 Black moves have been refuted.

## Resume at 20...Rb8

[known.tsv](split/known.tsv) has 19 complete Black wins.
[The four other histories](split/keys) index the raw split files.
Each numbered TSV holds only proven subtrees. Its matching gap file
contains the still missing obligations for **one candidate policy**.
Other Black choices may be better. These are variable-depth lists.
A small list need not imply a cheap proof.

| Move | Black subtrees | Open obligations | Search seconds |
|---|---:|---:|---:|
| [21.Kb5](split/1.gaps) | 10 | 7 | 2.084 |
| [21.Kb6](split/2.gaps) | 32 | 2 | 2.273 |
| [21.g6](split/3.gaps) | 37 | 1 | 2.463 |
| [21.Rd2](split/4.gaps) | 1 | 2 | 2.445 |

For instance, after 21.g6 Nxg6 the only missing subtree in this
policy starts at 22.Kb6 Rxb6 23.Bd2. In the 21.Kb5 line the candidate
22...Ng6 leaves 23.Bd2, 23.Nh3 and 23.b6. The seven gaps in file 1
instead assume 22...g6. No timeout is a draw.

## Verify on Linux

Run in the repository root. No GPU or tables are needed.

```bash
week=bench/deterministic/week
d=$week/recovery/strike/ten-g3/e5/ka5/g5-replies/wing
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/bin" "$t/white" "$t/out"
```

The script checks that all 99 raw split trees occur in the archived
Black wins. It replays the 144 Black trees and 38 White trees on
three full histories, then checks the 20...Rd2 move stream in each
history. It regenerates legal moves to count the exact missing
children for each row above. See `$t/out/missing` for the histories.

## Discovery and repeatability

The [attempts](attempts.tsv) and [pilot](pilot.tsv) logs include
failed searches on one low-priority GB10 CPU process. Each trial used
a fresh search. `used` counts slots, `wall_s` is elapsed time and
`peak_KiB` is maximum resident memory for that process. Pilot status
zero means the pilot proposed a strategy. Verification is separate. Raw proof numbers are
for the player to move. For split trials, the requested side can
differ from the winner in a returned tree.

For 20...Rd2 the White search combined depth-four split witnesses
with pilot responses down to three pieces. The 24...hxg6 position in
21.Bxd2 Nd5 22.cxd5 Re8 23.d6 cxd6 24.g6 hxg6 needed 36,018,672
expansions in trial p8/1, taking 9.18 seconds. The [reducer](../../shorter-rd2/reduce.cpp)
resolved seven conflicting White proposals by first occurrence
and kept 5,687 choices. Completion then used 187,296 guide steps
and took 1.09 seconds. Independent replay of that first history
took 0.07 and 0.11 seconds. See [stages](stages.tsv).
These timings are individual measurements on a shared worker.

To repeat the 23 direct Rb8 searches and four deeper splits,
then compare their output byte for byte, supply local antichess
WDL and DTZ directories in `WDL`. The script also rebuilds the
20...Rd2 proof from the ordered [candidate histories](rd2-inputs.zst).
Different tables may change completion.

```bash
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/regenerate.sh" "$t/pilot"
```
