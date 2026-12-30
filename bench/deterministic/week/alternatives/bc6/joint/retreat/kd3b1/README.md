# 19.Kd3 and the knight's square

After the **b1** retreat, **19.Kd3 d5** is a Black win. Replacing
only 17.Nb1 with **17.Nc2** gives White a win against the same
19...d5. The second result rules out one Black defense and leaves
the other defenses open. Both statements have separate certificates.

```text
1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5 9.Kc3 Qc7 10.Na3 Qxh2
11.Rxh2 d5 12.Rxh7 Rxh7 13.cxd5 c4 14.Kxc4 Rh3
15.Nxh3 Bxh3 16.gxh3 Kd8 17.Nb1 Nh6 18.d6 exd6 19.Kd3

3k1b2/1p3pp1/3p3n/8/8/3KP2P/5P2/1N3B2 b - - 1 19
```

### What changes on c2

After 17.Nc2 Nh6 18.d6 exd6 19.Kd3 d5 White can play **20.Nb4**.
Each Black capture in the following line is compulsory and unique.

```text
20.Nb4 Bxb4 21.Kd2 Bxd2 22.f4 Bxe3 23.f5 Nxf5
24.Bc4 dxc4 25.h4 Nxh4
```

White has no pieces left and wins. The same 20.Nb4 is impossible
for a knight on b1. The [short strategy](nb4.json) starts after
20.Nb4. The replay script restores the White choice and checks the
entire line starting after 19...d5.

### The b1 result

The [parent archive](../), [19.Na3](../na3/), [19.Kc5](../kc5/)
and the present result account for **17 of 18** White moves after
17.Nb1 Nh6 18.d6 exd6. Only **19.Kb4** remains open there. The
earlier choice of 18.d6 is an assumption. The [sibling result on
c2](../kc5c2/) leaves both 19.Kd3 and 19.Kb4 open on that route.

After 19...d5, the scout found Black certificates on 14 of 16
legal White replies. The remaining two were 20.Na3 Bxa3 and
20.Ke4 dxe4. Expanding the first gave 11 short results and two
harder replies. The second gave seven short results and five harder
replies. The branches meet after the two sacrifices in opposite
orders. [GPU measurements](gpu.tsv) include the full exploratory
batches.

For the 32 short cases the CPU [pilot](../../../../../recovery/strike/ten-g3/pilot/)
used three-piece exits, 1.45M slots, profile 14 and scale 1.
The [seven larger requests](request.tsv) used four-piece exits
and a small initial completion budget to extract candidate paths.
The [merged input](plan.zst) contains 2,718 lines. With Black
as the target, positive sign, six-piece pruning,
`PILOT_MERGE=first` kept the first move in each of 556 conflicting
occurrences. Those choices were proposals.

At `PILOT_DEFER_MISSING=1` and `PILOT_RESET_DEPTH=14` a 39.6M call
budget yielded 5,036,188 states with one deferred choice after
15,833,920 calls. Resuming from that unfinished stream with
`PILOT_RESUME_MOVES` and depth 48 required 8,130 calls. Both
verifiers accepted the completed strategy. Its maximum height is
162 plies with 5,036,996 states, 3,151,271 Black choices and
292,991,458,511,333,460,414 unfolded nodes.

### Replay both results

On Linux with Bash, zstd and the [week binaries](../../../../../build.sh),
run from the repository root

```sh
d=bench/deterministic/week/alternatives/bc6/joint/retreat/kd3b1
bash "$d/replay.sh" "$WEEK_BIN" new-kd3
```

Two engines replay each result across the four combinations of
capture order and sacrifice order. The Black stream must match
[the checked counts](checked.tsv). The White strategy must be a
13-node win under each history. Neither the seed plan nor endgame
tables are needed for verification.
