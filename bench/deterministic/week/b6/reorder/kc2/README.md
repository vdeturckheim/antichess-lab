# Giving away the king on c2 loses in six move orders

Black wins after **17.Kc2** in the following antichess line. The [parent strategy](../) still has other White choices. This refutes one candidate move at each of two positions on the route to **3...axb6**. It leaves 3...axb6 and 1.c4 open.

```text
1.c4 b5 2.cxb5 d6 3.b6 axb6 4.Qc2 Rxa2 5.Qxc7 Qxc7
6.Rxa2 Qxc1 7.Ra5 bxa5 8.g4 Bxg4 9.Kd1 Qxd2 10.Kxd2 Bxe2
11.Bxe2 Nc6 12.Nf3 g5 13.Nxg5 h6 14.Nxf7 Kxf7
```

For each of Kc1 and Kd1 use any of these move orders, then 17.Kc2.

| White king move | Black reply | White move | Black reply |
|---|---|---|---|
| 15.Kc1 or 15.Kd1 | a4 | 16.b3 | axb3 |
| 15.Kc1 or 15.Kd1 | a4 | 16.b4 | axb3 en passant |
| 15.b4 | axb4 | 16.Kc1 or 16.Kd1 | b3 |

```text
After 17.Kc2               After 17...bxc2
8 . . . . . b n r          8 . . . . . b n r
7 . . . . p k . .          7 . . . . p k . .
6 . . n p . . . p          6 . . n p . . . p
5 . . . . . . . .          5 . . . . . . . .
4 . . . . . . . .          4 . . . . . . . .
3 . p . . . . . .          3 . . . . . . . .
2 . . K . B P . P          2 . . p . B P . P
1 . N . . . . . R          1 . N . . . . . R
  a b c d e f g h            a b c d e f g h
```

Black must take the non-royal king. One continuation in the proposal is 18.Na3 c1=N 19.Rxc1. The [verified graph](reference) includes the compulsory capture, covers all 21 White replies to it, and has 2,414,378 distinct states, 1,532,279 Black decisions and a longest continuation of 166 plies. It fits in an [878,927-byte archive](strategy.zst). All six full-history checks agree in each verifier. Both reject 17...b2.

## Reproduce on Linux

```bash
w=bench/deterministic/week
d=$w/b6/reorder/kc2
t=$(mktemp -d)
bash "$w/build.sh" "$t/tools"
bash "$d/replay.sh" "$t/tools" "$t/check"
```

The archive contains ranks of choices in legal move order. No table files are needed for replay. On a shared GB10, [replaying all histories](replay.time) including compilation of the two helpers took 76.91 s. For optional rediscovery, supply local antichess tables in WDL to the [pilot tools](../../../recovery/strike/ten-g3/pilot/). File availability can change discovery.

```bash
p=$w/recovery/strike/ten-g3/pilot
PILOT_CACHE=1 bash "$p/build.sh" "$t/pilot"
bash "$d/replay.sh" "$t/tools" "$t/discover" "$t/pilot"
```

[Planning](search.tsv) after the capture took 10,887,355 expansions and produced 500 paths. [Completion](completion.tsv) used 8,698,670 steps. The [first discovery](discovery.tsv) with a packed completion index took 43.23 s summed across planning, completion and both checks after the capture. Repeating with the ordinary index reproduced the exact plan and every move. [The combined run](reproduce.time) including six-history replay took 133.91 s. The time files report elapsed and user seconds, peak KiB and exit status.
