# White can hold against 20...Bb5

After [17.f3 Rxf3 18.gxf3 Rh3 19.Nxh3](../README.md) Bd7 20.Nf2 Bb5,
the verified policy begins **21.f4**. Both replay programs find
7,436,920 states, 4,912,413 White choices, 19,260,801 legal Black moves
and 15,245 terminal White wins. Repetitions within the safe set are
allowed. This establishes White can avoid defeat. Whether White can
force a win here remains open in this experiment.

Together with the [earlier replies](../README.md) and the
[two transpositions](../kd8/README.md), this accounts for five of the
fourteen replies to 19...Bd7 20.Nf2. Those five are Bc6, c5, Kd8,
Bc8 and Bb5. A capped proposal for e5 did not settle it.

To check the artifact from the checkout root, use Linux, zstd, Bash
and a C++23 compiler. Neither checker requires tablebases.

```bash
d=bench/deterministic/week/recovery/strike/nxh3
t=$(mktemp -d)
bash "$d/extra/replay.sh" "$t/check"
```

The optional regeneration starts from the 1,349 candidate histories
in `bd7b5.keys.zst`. They guide White choices, and no outcome from a
search or table is accepted as proof. Use the same Cargo setup and WDL
paths as the [Kd8 experiment](../kd8/README.md). Build the ordinary
proposal program with the parent script, leaving symmetry disabled.

```bash
export WDL  # Set to absolute directories first.
bash "$d/replay.sh" "$t/build" --regenerate
bash "$d/extra/replay.sh" "$t/regenerate" "$t/build/propose"
```
