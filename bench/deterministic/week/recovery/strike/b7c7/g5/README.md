# White wins against 8...g5

**9.Rxh7 wins** from the [exact antichess history](manifest) below. The only legal response is 9...Rxh7. White plays 10.Qxe8 and wins against **all 21 replies**. This closes a previously open branch in the [2.Qb3 investigation](../). Black has fifteen other legal choices on move eight. This proof gives no verdict on 2.Qb3 or 1.c4.

```text
1.c4 Nc6 2.Qb3 Nb4 3.Qxb4 d5 4.cxd5 Qxd5 5.Qxb7 Qxg2
6.Qxa8 Qxh2 7.Qxc8 Qxf2 8.Kxf2 g5
```

The [certificate](proof.zst) stores 1,874,695 White decisions. Two independent checkers on two GB10 machines agreed on 3,062,747 distinct positions, 5,372,454,867,714,826,275,759 unfolded visits and a longest continuation of 180 plies. Repeated positions inflate the unfolded count. The graph has no circular justification.

## How the last defense failed

The [earlier sample](../) contained White wins against 20 moves. The final defense was **10...Rh2**. After [11.Qxe7](../rh2/next/material/), Black can avoid defeat. White instead plays **11.Qxf8 Rxf2 12.Qxe7**. Captures are compulsory in antichess. The order in which the queen takes pieces matters.

We closed the two missing positions in the [partial strategy](../rh2/next/qc1/). The first critical line is

```text
12...Nxe7 13.Nh3 Rxf1 14.Nxg5 Rxc1 15.Nxf7 Rxb1 16.Rxb1
```

The second runs

```text
12...Rxf1 13.Qxc7 Rxc1 14.Qxc1 Nh6 15.Nc3 Ng8 16.Nd5 Nf6
17.Nxf6 g4 18.Nxg4 f6 19.Nxf6 a5 20.a3
```

[Both lines](lines.uci) are checked against the final move stream. The two critical positions needed very different amounts of work. The [White pilot](../../ten-g3/pilot/) could consult six-piece tables to prune adverse moves but accepted favorable exits only at four or three pieces. It then had to produce explicit moves all the way to terminals.

| Generation from | DFPN expansions | Verified states | Elapsed through both checks |
|---|---:|---:|---:|
| [After 15...Rxb1](long/) | 800,370 | 2,703,839 | 93.86 s |
| [After 19...a5](short/) | 3,120 | 4,177 | 0.26 s |

Times cover these two successful subproblems under load. They exclude prior failed attempts, the earlier sibling searches, merging and verification of the complete strategy. The final graph can select shorter continuations at shared positions.

## Reproduce

On Linux with Bash, C++23, SQLite and Zstandard, run from the repository root

```sh
week=bench/deterministic/week
p=$week/recovery/strike/b7c7/g5
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$p/replay.sh" "$t/bin" "$t/white" "$t/proof"
bash "$p/candidates.sh" "$t/bin" "$t/follow"
```

These tests require no GPU or tables. To regenerate the late subgraphs, first build the [pilot](../../ten-g3/pilot/) and point `WDL` at local antichess tables. The research table collection is not distributed. Table availability affects which proposals are found.

```sh
pilot=$week/recovery/strike/ten-g3/pilot
bash "$pilot/build.sh" "$t/generator"
for part in short long;do
    read -r key limit slots steps profile scale <"$p/$part/request.tsv"
    PILOT_PRUNE=6 bash "$pilot/run.sh" "$t/generator" "$key" "$t/$part" \
        "$limit" "$slots" "$steps" "$profile" "$scale"
    cmp "$t/$part/verified/sign" "$p/$part/sign"
done
```

## Retiring the failed defense

The [direct CUDA screen](gpu.times) returned no proof in 16 requests at 42.1 million slots each, including the now solved 8...g5. The [White CPU screen](siblings.log) tried the other fifteen replies at 12.6 million slots, profile 16, scale 4 and split depth 4. The [Black screen](black.log) used 10 million slots and depth 5. Neither screen settled another eighth move. The different objectives and budgets do not support a speed comparison.

Two alternatives, **8...h5** and **8...Nf6**, had three and five pending histories under the selected Black plans. [Replay](candidates.sh) checks 43 sibling wins, joins those plans and reproduces [five distinct boards](bottlenecks). One of the five then yielded a [4,373-node Black win](found.zst). Three move orders after 8...h5 converge after one more forced Black capture. We selected one of those histories and two after 8...Nf6 for further work. A proof found on one history must still pass replay on each other history before use. A different Black strategy can change this set.
