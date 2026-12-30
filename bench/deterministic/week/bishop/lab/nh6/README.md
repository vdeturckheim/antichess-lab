# Four White moves left after 9.Kf2 Nh6

After **1.c4 b5 2.cxb5 d6 3.b6 cxb6 4.g4 Bxg4 5.f3 Bxf3 6.Nxf3 g5 7.Nxg5**, [White can avoid losing against both queen moves](../rook/). Here we try **7...h5** instead. Both **8.Nxf7 Kxf7** captures are compulsory. One of White's choices is **9.Kf2**.

```text
After 9.Kf2 Nh6

8  r n . q . b . r
7  p . . . p k . .
6  . p . p . . . n
5  . . . . . . . p
4  . . . . . . . .
3  . . . . . . . .
2  P P . P P K . P
1  R N B Q . B . R
   a b c d e f g h
   White to move
```

Black has wins against **21 of 25** White moves. Only **10.d3, 10.d4, 10.Kf3 and 10.Rg1** are unclassified in this screen. A winning strategy against all four would eliminate 9.Kf2. To refute the 7.Nxg5 line, Black would also need to beat every other ninth move. That would leave White's other moves earlier in the opening available.

The [archive](proofs.zst) contains 31,528 replay nodes. A broader four-level CUDA screen on a Linux GB10 produced [17 wins](keys) at this decision. Two workers split the other eight choices. The CPU solved **10.a3, 10.Qe1, 10.Kg2 and 10.h4** at 11.6 million slots each. Raw successful CPU jobs are [here](cpu2.csv) and [here](cpu3.csv). Their columns give full history, expansions, slots used, subproof count, remaining gaps and elapsed seconds. Each confirmed leaf is a complete strategy against all White continuations from that leaf.

## Reproduce

From the repository root, build the native tools and replay without tables or a GPU.

```bash
week=bench/deterministic/week
d=$week/bishop/lab/nh6
t=$(mktemp -d)
bash "$week/build.sh" "$t/w"
bash "$d/replay.sh" "$t/w" "$t/check"
```

To regenerate the same targets with a [resident CUDA worker](../../../gpu/), use its service directory as `owner`.

```bash
bash "$d/replay.sh" "$t/w" "$t/repeat" "$owner"
cmp "$t/repeat/trees" "$t/repeat/rerun"
```

The [targeted GPU run](targeted.tsv) recovered 15 trees at 1.08 million slots and two more at 5.5 million. Together with four CPU jobs, initial replay and verification, the [repeat](reproduction.time) took 2.32 s and 394,240 KiB peak process RSS. All trees matched byte for byte. This time excludes discovery. The original [first](wave1.tsv), [second](wave2.tsv), [third](wave3.tsv) and [fourth](wave4.tsv) measurements include other branches starting with alternate Black replies to 9.Kf2. None provides a time estimate for solving 1.c4.
