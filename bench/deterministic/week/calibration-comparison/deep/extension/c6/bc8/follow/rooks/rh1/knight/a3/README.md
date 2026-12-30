# The 29.a3 branch after 28.Rh2 gxh2

**Black wins against 29.a3 with 29...f5** on [the 1.c4 c6 line](../../../). The [full strategy](strategy.zst) covers all 18 White moves. Both checkers agree on [4,931,215 distinct states, 3,164,147 Black decisions and a longest continuation of 184 plies](sign). This brings coverage after 28...gxh2 to **16 of 19** White replies at this checkpoint. The remaining choices here are 29.Kc2, 29.Rg1 and 29.Ra1.

The critical continuation was **30.Rg1 hxg1=B 31.Kb4 Bc5 32.Kxc5 Kc7 33.Kb4 Ng5**. The bishop sacrifice forces the king onto c5. A [first screen](screen.sh) checked 22 of the 28 Black moves after 31.Kb4 as losses. Of the six [remaining choices](choices), 31...Bc5 provided a complete win. This leaves the status of the other five candidates outside the scope of that result.

```text
After 31.Kb4              After 32...Kc7            After 33.Kb4 Ng5

8  . . k . . . r .        8  . . . . . . r .        8  . . . . . . r .
7  . . . . p . . n        7  . . k . p . . n        7  . . k . p . . .
6  . . . . . . . .        6  . . . . . . . .        6  . . . . . . . .
5  . . . . . p . P        5  . . K . . p . P        5  . . . . . p n P
4  . K . . . . . .        4  . . . . . . . .        4  . K . . . . . .
3  P . . . . . . .        3  P . . . . . . .        3  P . . . . . . .
2  . . . . . . . .        2  . . . . . . . .        2  . . . . . . . .
1  . . . . . . b .        1  . . . . . . . .        1  . . . . . . . .
   a b c d e f g h           a b c d e f g h           a b c d e f g h
```

## What changed

Searching the ten replies to 32...Kc7 separately solved nine. A search started at 32.Kxc5 stopped at its budget but found the **missing tenth strategy**. The [new selector](METHODS.md) extracted its 4,505 paths from that unresolved graph. Completion and two independent replays of 33.Kb4 took 110.85 seconds after extraction. The [joined strategy](join.sh) combines 29 previously verified tree inputs and seven DAGs, rechecking from the full history. The child graphs overlap. Adding their state counts would overstate the size of the resulting proof.

Two more transfers help other searches. [Swapping the pawn and king moves](transpose.sh) gives two complete Black responses under **29.Kc2 f5 30.Rg1 hxg1=B**. The first uses 31.a3 Ng5. The second uses 31.a4 Rg3. The latter arrival changes the quiet clock and adds an inert en passant marker. Both legal move sets coincide and the [476,223-state strategy](transpose.tsv) passes unchanged under both histories. Together with the [four earlier wins](../last/support.tsv), six of eleven White replies are covered there.

The [other transfer](alias.sh) starts with the proof of 33.Kb5 Rd8. It extracts answers to 34.Ka4 and 34.Ka5 for the different route **33.Kb4 Rd8**. Both [transferred strategies](alias.tsv) pass independent replay. The complete 29.a3 proof uses 33...Ng5 instead.

## Offline verification

From repository root on Linux with Bash, C++23, zstd and the usual week build dependencies. No network or endgame tables are required. The first script checks the entire 29.a3 claim. The rest independently audit intermediate results and reproduce the join from earlier sibling packages.

```bash
w=bench/deterministic/week
d=$w/calibration-comparison/deep/extension/c6/bc8/follow/rooks/rh1/knight/a3
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$d/verify.sh" "$t/week" "$t/root"
bash "$d/screen.sh" "$t/week" "$t/screen"
bash "$d/replay.sh" "$t/week" "$t/ten"
bash "$d/transpose.sh" "$t/week" "$t/swapped"
bash "$d/alias.sh" "$t/week" "$t/extracted"
bash "$d/join.sh" "$t/week" "$t/joined"
cmp "$d/sign" "$t/joined/joined/verify-dag.tsv"
```

The timing logs measure [the nine earlier replies](partial.time), [all ten replies](replay.time), [the full join](join.time), [a direct replay of 29.a3](verify.time) and both transfer tests ([pawn order](transpose.time), [king order](alias.time)). See [methods and optional search](METHODS.md) for the settings and the limits of the comparison.
