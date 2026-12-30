# One complete branch under 5.Nf3

**Black wins after 10.Na3 in the line below.** The [parent certificate](na3) covers 1,202,314 distinct states and 760,245 Black moves. The longest remaining line takes 182 plies. Both independent verifiers accepted the complete history.

```text
1.c4 b5 2.cxb5 d6 3.Qc2 Bb7 4.Qxh7 Rxh7
5.Nf3 Rxh2 6.Rxh2 Bxf3 7.exf3 Nc6 8.bxc6 e6 9.Rh6 Nxh6 10.Na3

  Black to move
8 r . . q k b . .
7 p . p . . p p .
6 . . P p p . . n
5 . . . . . . . .
4 . . . . . . . .
3 N . . . . P . .
2 P P . P . P P .
1 R . B . K B . .
  a b c d e f g h
```

The Black strategy starts with **10...Qb8**. The [earlier search](../) supplies 310 checked sibling trees around 16 [targets](targets) in one proposed strategy for 5.Nf3. Two of those targets lie under 10.Na3, where 65 existing sibling trees joined the two new proofs. Both gaps start with 11.b4 Qxb4 12.Bb2 Qxa3 13.Bxg7 Bxg7.

| Continuation | Distinct states | Longest line | Search | Completion | Both checks |
|---|---:|---:|---:|---:|---:|
| [14.Bc4 Bxa1 15.Bxe6 Qxf3 16.gxf3](1.zst) | 23,845 | 70 plies | 0.32 s | 0.13 s | 0.01 s |
| [14.d4 Qxf3 15.gxf3 Bxd4 16.Kd2](2.zst) | 1,175,245 | 170 plies | 1.41 s | 27.11 s | 1.46 s |

Replacing this whole branch with its verified parent leaves **14 unresolved positions**. Three follow 7.exf3, all through 10.f4. Eleven follow 7.gxf3. The count applies to this fixed plan. Neither 5.Nf3 nor 3.Qc2 nor the outcome of 1.c4 follows from it.

## A shared target after 7.gxf3

Target 9 in the original list reaches this position.

```text
7.gxf3 Nc6 8.bxc6 e6 9.Rh6 Nxh6 10.Na3 Qc8 11.Nb5 Qa6
12.Nxc7 Qxc6 13.Nxa8 Qxf3 14.exf3 Kd8 15.Nc7 Kxc7 16.b4 f5

  White to move
8 . . . . . b . .
7 p . k . . . p .
6 . . . p p . . n
5 . . . . . p . .
4 . P . . . . . .
3 . . . . . P . .
2 P . . P . P . .
1 R . B . K B . .
  a b c d e f g h
```

**Black wins against 16 of the 18 legal replies** to 16...f5. The two remaining choices are 17.Ke2 and 17.b5. The important overlap is

```text
17.Ke2 f4 18.b5  a6 19.bxa6
17.b5  f4 18.Ke2 a6 19.bxa6
```

These histories reach the same position with the same zero clock. The plan leaves nine missing positions after 17.Ke2 and twelve after 17.b5. The union contains [twelve](f5.gaps). Search can therefore prioritize the nine shared positions. Any proposed solution still needs both history checks. This overlap is specific to this policy.

A direct four-piece search on target 9 hit 56.1 million slots without a proposal. Splitting after 16...f5 exposed smaller jobs. In particular, 17.Bg2 f4 18.Ke2 reached the same board as 17.Ke2 f4 18.Bg2. Reusing the latter plan, then adding two other pilot branches and the solved siblings, produced [a verified win after 17.Bg2](3.zst). The graph for the split uses [109 sibling trees](f5.zst) and five independent streams, numbers 3 through 7 in [wins](wins). Each completed move-17 branch is verified again from its own prefix.

## Reproduce the checks

Run on Linux from the repository root with the [week dependencies](../../../), Bash, a C++23 compiler, SQLite and zstd. All positions carry their entire UCI history starting with `x`. No external tables, database or GPU are required for replay.

```bash
w=bench/deterministic/week
d=$w/routes/merge
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/tools"
bash "$d/build.sh" "$t/bin"
bash "$d/nf3/replay.sh" "$t/tools" "$t/bin" "$t/out"
```

The [wrapper](replay.sh) reconstructs all legal White siblings of the 16 targets, checks the exact tree coverage, decodes move indices with [ranks.cpp](../../../recovery/strike/ten-g3/pilot/ranks.cpp) and runs both the array and bitboard verifiers. It saves the full 10.Na3 stream as `out/complete/1.dag` and the 14 remaining histories in `out/residual`. The nested replay writes the 16 accepted child signatures to `out/accepted` and compares the 12 missing positions byte for byte. [Replay](replay.log) took [19.68 s](replay.time) including compilation of the rank decoder, with the week and merge tools already built.

## Search settings and limitations

The [pilot measurements](pilot.tsv) include the first 2.63 million slot screen on all 16 histories, a second screen on the remaining 14, and selected follow-ups. A row with zero proposed paths carries no outcome. Proof and disproof numbers rank work only. The [completion measurements](finish.tsv) record successful runs. `plans` counts entries in the guide's plan map. The last three groups measure completion and both verification processes in wall seconds, user seconds and peak KiB. [wins](wins) gives each full prefix, mover result, unfolded visits, distinct states, stored choices and maximum plies. Times are individual process measurements, rounded to 0.01 s. They exclude the earlier search for these positions and table preparation. Other workloads were active, including a brief overlap with another screening pass during the second completion. The numbers do not establish a hardware speedup.

To repeat the search for the two upper proofs, build the [native pilot](../../../recovery/strike/ten-g3/pilot/) with the optional compact guide. Set `WDL` to your local antichess table directories. The original run used local WDL probes through six pieces and a guide reporting missing DTZ files. Different tables can change the proposals. Replay above is the reproducible test of the shipped result.

```bash
p=$w/recovery/strike/ten-g3/pilot
bash "$p/build.sh" "$t/pilot"
export PILOT_SIDE=black PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
export PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1 PILOT_PATH_LIMIT=511
for i in 1 2
do
    key=$(sed -n "$i"p "$d/nf3/targets")
    "$t/pilot/pilot" "$key" 4 16700000 14 5 >"$t/$i.plan"
    "$t/pilot/finish-small" "$key" "$t/$i.plan" 32700000 "$t/generated$i"
    printf '%s\t1\n' "$key" >"$t/manifest$i"
    "$t/tools/verify-dag" "$t/generated$i" <"$t/manifest$i" >"$t/sign$i"
    "$t/tools/verify-dag-bits" "$t/generated$i" <"$t/manifest$i" | cmp - "$t/sign$i"
done
```
