# 3.a3 loses to 3...Bh3 after 1.c4 b5 2.cxb5 d6

**Black wins after 3.a3.** The bishop on c8 can reach h3 because Black has already played ...d6. White has two compulsory captures. Black has a finite winning strategy against both. This closes one of the ten previously unresolved third moves in the [baseline](../baseline.tsv). The [combined report](coverage.tsv) now contains **13 Black wins and nine unknowns**. A win against all 22 would refute 1.c4.

```text
After 3...Bh3              After 4.Nxh3               After 4.gxh3
8 r n . q k b n r          8 r n . q k b n r          8 r n . q k b n r
7 p . p . p p p p          7 p . p . p p p p          7 p . p . p p p p
6 . . . p . . . .          6 . . . p . . . .          6 . . . p . . . .
5 . P . . . . . .          5 . P . . . . . .          5 . P . . . . . .
4 . . . . . . . .          4 . . . . . . . .          4 . . . . . . . .
3 P . . . . . . b          3 P . . . . . . N          3 P . . . . . . P
2 . P . P P P P P          2 . P . P P P P P          2 . P . P P P . P
1 R N B Q K B N R          1 R N B Q K B . R          1 R N B Q K B N R
  a b c d e f g h            a b c d e f g h            a b c d e f g h
```

| White capture | First Black answer | [Expanded subtree nodes](children.sig) |
|---|---|---:|
| 4.Nxh3 | 4...g5 | 2,122 |
| 4.gxh3 | 4...Nh6 | 234,952 |

The extra two nodes are the positions after 3.a3 and 3...Bh3. The [archive](moves.zst) encodes 237,076 tree nodes in 26,924 bytes. These are strategy sizes. Transpositions can occur in several branches. No external tables, evaluations or unresolved leaves enter the proof.

## What closed the branch

The earlier [fourth-move census](../../armsprint/census/) had already covered 4.Nxh3. On the fourth GB10, CPU repair [wave 529](waves.tsv) completed 4.gxh3. Two [DFPN trials](trace.tsv) took 63,298,882 and 42,848,632 expansions. The first kept 46 subtrees and listed 12 pending positions. The last trial targeted **4...Nh6 5.Qc2 Kd7 6.Qxc7 Kxc7 7.f4 Ng4 8.hxg4** and returned a complete strategy there. The [repair report](finish.tsv) records 65 library hits across this job. The rest of the wave included other work. The opening census first showed this gain **14 h 7 min 47 s** after the start of the experiment. That interval includes many other tasks and uses prior checkpoints. Neither historical priority nor a time to solve 1.c4 follows from it.

```text
After 8.hxg4
8 r n . q . b . r
7 p . k . p p p p
6 . . . p . . . .
5 . P . . . . . .
4 . . . . . P P .
3 P . . . . . . .
2 . P . P P . . P
1 R N B . K B N R
  a b c d e f g h
```

## Reproduce the verification

From the repository root on Linux with the [week prerequisites](../../#reproduce-from-the-public-archive), run

```bash
p=bench/deterministic/week
t=$(mktemp -d)
CERT_NODES=2000000 bash "$p/build.sh" "$t/tools"
bash "$p/final/a3/replay.sh" "$t/tools" "$t/checked"
```

Both rule implementations replay the whole tree from the opening. The test [extracts](extract.cpp) the two responses and replays them individually. With just one inserted into a fresh database the position must stay open. Adding the second must give [both parent results](gain.tsv). The final assembler checks the forced second move, regenerates all 22 choices, replays the previous 12 wins and the new proof, and refuses a premature full certificate. [Clean checks](checks.tsv) on four GB10s took 4.39–7.87 seconds each including helper compilation with the week tools prebuilt.

## Rediscover without the earlier book

A separate single-threaded CPU run started directly after 3.a3 with a fresh database and no endgame files. It found a different, independently checked [276,771-node strategy](cold.sig) after [16 trials](cold.trace) totalling 379,300,193 expansions. [Discovery](cold.time) took **66.48 s** excluding the two independent checks. Starting at the right position and knowing which budget to use makes this a retrospective reproduction. It cannot predict the cost of finding the other nine proofs.

```bash
d=$p/final/a3
k=xc2c4b7b5c4b5d7d6a2a3
unset WDL WDL_PIECES PRIOR_GRAPH NOMINATIONS REPAIR_EXPORT
"$t/tools/repair" "$t/empty.db" "$k" black 26 64000000 16 \
    "$(( $(date +%s) + 520 ))" "$t/cold" 2>"$t/trace"
"$t/tools/check" <"$t/cold/win.tsv" |cmp - "$d/cold.sig"
"$t/tools/bits" <"$t/cold/win.tsv" |cmp - "$d/cold.sig"
sha256sum "$t/cold/win.tsv" |cut -d' ' -f1|cmp - "$d/cold.sha256"
```

Trace fields are full history, slot limit, profile, scale, split depth, expansions, kept subtrees, pending positions and cumulative book hits. Report fields are history, target, steps, sign, tree size, gaps, graph size, hits and inserts, followed in the live report by wave and the scheduled gap count. The [census](counts) gives the Unix timestamp, White wins, Black wins, unresolved Black replies and unresolved third moves across the original ten rows. Timings give elapsed seconds, user seconds, peak KiB and exit status.
