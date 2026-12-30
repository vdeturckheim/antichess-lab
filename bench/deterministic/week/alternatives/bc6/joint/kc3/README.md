# Two White choices survive the 9...Qc7 investigation

After **1.c4 Nc6 2.b4 Nxb4 3.Qa4 Nxa2 4.Qxa7 Rxa7 5.Rxa2 Rxa2
6.Bb2 Rxb2 7.e3 Rxd2 8.Kxd2 c5 9.Kc3 Qc7**, White has **21** legal
moves. Black has a checked winning strategy against **19** of them.
The remaining moves are **10.Na3** and **10.Kb4**.

On the Black lines below, only one White choice remains open in
each case. The certificates do not establish that either choice
saves the game. They also give no verdict on 9.Kc3, 8...c5 or 1.c4.

| White decision | Legal moves | Black wins checked | Unresolved |
|---|---:|---:|---|
| 10th move after 9...Qc7 | 21 | 19 | 10.Na3, 10.Kb4 |
| 10.Na3 Qxh2 11.Rxh2 b5 | 3 | 2 | 12.Nxb5 |
| 10.Kb4 Qxh2 | 2 | 1 | 11.Rxh2 |
| 11.Rxh2 cxb4 12.Rxh7 Rxh7 on the king line | 14 | 13 | 13.c5 |

The knight line has a forced **11.Rxh2**. On the king line, Black
beats 11.Kxc5 and **12.Rxh7** is forced after 11.Rxh2 cxb4.
Black's moves in the table are selected moves. Other Black defenses
can still improve on them.

## What changed the search

After 10.Na3 Qxh2 11.Rxh2 b5 the two refuted choices meet at the
same position when White takes the b-pawn with the c-pawn.

```text
12.Rxh7 Rxh7 13.cxb5 c4
12.cxb5 c4 13.Rxh7 Rxh7
```

Both prefixes have separate replayed certificates. Black also covers
White's other choices on those lines, including 13.Nxb5 after
12.Rxh7 Rxh7.

On the king line, the two largest strategies cover 13.Nc3 and
13.Na3. After 13.Nc3 bxc3 14.c5 b6 15.cxb6 Ba6 a pilot gave a
provisional Black plan. Completion first exhausted 10.8 million
steps. Resuming with 18.5 million steps left two unanswered exits.
A second resume raised the search for irreversible moves from depth
14 to 38 and completed the strategy in 18,045 additional steps.
Only the checked move stream is evidence for the win.

## Independent replay

Run on Linux with zstd, Bash and the [week build](../../../../build.sh)
dependencies. No GPU, search or endgame tables are needed.

```bash
week=bench/deterministic/week
d=$week/alternatives/bc6/joint/kc3
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/audit"
cmp "$t/audit/open" "$d/open"
```

The replay script enumerates all White choices from the full opening,
checks the legality of the selected Black replies, and requires the
35 proved histories to match exactly the archive's signed roots.
The array and bitboard engines then verify each Black strategy. The
two unresolved histories are written to `open` separately. To reuse the
checked sources, pass `$t/audit/cuts/manifest` and `$t/audit/cuts`
to the Black joiner. The archive has a header consisting of `@` and
the UCI history before each compact move stream.

[Checked results](checked.tsv) record history, outcome relative to
the player to move, unfolded visits, states, choices and height. All
35 roots are Black to move. Summing individual replays gives
9,408,871 states, with overlaps counted separately. Replay on a
loaded GB10 took [50.69 seconds](replay.time) with prebuilt tools,
peaking at 1,788,608 KiB.

## Search records

[GPU passes](gpu.tsv) are raw batch counters. Batches include
candidates that did not enter the final strategy. The labels denote
the 10th-move sweep, the options inside the knight line, 11.Kxc5
and its siblings, the king line's 13th-move sweep and the continuations
after 13.Nc3. [Pilot records](search.tsv) give the successful CPU
cut searches before replay, including slot budgets and proof and
disproof numbers. They used Black as target, profile 14, scale 6,
four-piece exits and six-piece pruning. These selected trials do
not measure end-to-end discovery cost.
