# Two more verified Black answers on move four

**After 1.c4 b5 2.cxb5 d6, Black beats 3.Na3 e6 4.f4 and 3.b4 e6 4.f4.** We reached both results by giving wider groups one deeper direct search. This leaves eight White choices open after 3.Na3 e6 and seven after 3.b4 e6. Both third moves remain unresolved.

| White third move | Winning continuation for Black | Tree nodes |
|---|---|---:|
| Na3 | 4...Nc6 5.bxc6 g5 6.fxg5 Qxg5 | [11,633](A.zst) |
| b4 | 4...Nc6 5.bxc6 Qg5 6.fxg5 g6 | [11,534](C.zst) |

```text
After 3.Na3 e6 4.f4       After 3.b4 e6 4.f4

8  r n b q k b n r        8  r n b q k b n r
7  p . p . . p p p        7  p . p . . p p p
6  . . . p p . . .        6  . . . p p . . .
5  . P . . . . . .        5  . P . . . . . .
4  . . . . . P . .        4  . P . . . P . .
3  N . . . . . . .        3  . . . . . . . .
2  P P . P P . P P        2  P . . P P . P P
1  R . B Q K B N R        1  R N B Q K B N R
   a b c d e f g h           a b c d e f g h
```

In both lines the knight offer makes White capture on c6. Black then offers a piece on g5. The queen sacrifice in the second line is legal even though a pawn takes it immediately. The proof must continue to terminal positions.

The same two strategies also pass after **3.f4 e6 4.Na3** and **3.f4 e6 4.b4**. We replay each full history, including the different en passant fields. These transfers cannot establish a new Black defense against 3.f4. White already has a winning alternative to both moves after 3...e6.

## What the search covered

The earlier [shallow search](../../routes/shallow/) had 554 open fourth moves against the still-pending Black replies. By this checkpoint the book already had a [45,257-node Black strategy](exclusion.zst) against 3.f4 Bg4 4.h3. That leaves 553 for the repeat. Other totals in historical reports include sibling moves below third moves which have since been proved losing.

The four Linux GB10 workers used the [history-aware splitter](../../routes/merge/nf3/next/) with Black as the target, 10,400,000 slots, profile 14, scale 0 and extraction depth 4. The searches expanded 5,745,920,251 nodes and used 2,017.16 summed search seconds. A positive pending count means that the selected strategy was incomplete. Of the 553 searches, two returned complete independently verified strategies. No draws follow from the other 551 results.

| Worker | Keys | No prior direct Black repair in this scheduler | Wins | Search log |
|---|---:|---:|---:|---|
| A | 189 | 180 | 1 | [CSV](A.csv) |
| B | 171 | 140 | 0 | [CSV](B.csv) |
| C | 111 | 89 | 1 | [CSV](C.csv) |
| D | 82 | 76 | 0 | [CSV](D.csv) |

CSV rows list the full key, expansions, used slots, extracted trees, pending histories and search seconds. The time files list elapsed seconds, user seconds, peak KiB and exit code for each batch, including compilation. Worker C first tried 92 positions from 3.b4 and then ran a separate 19-position batch under 3.Qa4. Its time file covers only that second batch. On A the full batch took 280.80 s with three search processes and other workloads active. This experiment cannot predict the time needed for any remaining third move.

## Deployment

The weekly controller normally schedules a direct Black repair on children of parents with at most four missing replies. Its broader day-one fallback applies only if at least ten third moves remain unresolved. With nine left, **485 of the 553 fourth moves had zero direct Black attempts recorded by that controller**. Other searches, including the earlier shallow pass, had visited them.

The [queue](../../queue.awk) now nominates one untried wide-group child per wave when there are at least four CPU jobs and the broader mode is off. The smallest group wins ties on priority, followed by lexical key order. Explicit focus and reserved route work retain precedence. The extra nomination stops once every remaining child has a direct Black repair. This uses the existing worker budget. We tested the queue on all four machines and compared each predeployment prediction with the next live dispatch. The files ending in `.attempts`, `.probe` and `.dispatch` record the prior visit counts, test prediction and next observed assignment. Both wins came from the separate screen, before the policy changed.

## Reproduce

From the repository root on Linux with Bash, C++23, SQLite development files and zstd, run

```bash
week=bench/deterministic/week
d=$week/armsprint/revisit
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/week"
bash "$d/replay.sh" "$t/week" "$t/check"
```

The offline replay checks the candidate set, logged wins, scheduler samples and all [five signatures](verified) using the two independent rule implementations. To repeat the native search on one worker, use

```bash
bash "$d/screen.sh" "$t/week" "$d/A.keys" "$t/A" 3 10400000
```

The same command accepts the other three key files. Worker C's combined key file reproduces both its batches in a single invocation.
