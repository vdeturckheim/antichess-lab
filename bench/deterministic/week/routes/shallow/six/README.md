# Six fewer gaps after 3.Qa4

**3.Qa4 is open.** After 1.c4 b5 2.cxb5 d6 3.Qa4, Black needs one complete winning defense. Five verified strategies cover six of the [previously missing histories](../open.tsv). The [remaining list](remaining) has six gaps for 3...Ba6, ten for 3...Na6 and seven for 3...Nc6. Each count is specific to one proposed strategy.

## One proof covers two capture orders

* 3...Na6 4.Qxa6 Bxa6 5.bxa6 Qb8 6.b3 Qxb3 7.axb3 Kd7
* 3...Ba6 4.Qxa6 Nxa6 5.bxa6 Qb8 6.b3 Qxb3 7.axb3 Kd7

After **8.b4 Kc8** the search found plans for 21 of 22 replies at 8.8 million slots per child. Retrying 9.Na3 at 118 million slots found the last plan. Completing the combined strategy and replaying it from each history gave 1,232,108 distinct states and 744,892 Black decisions per history. This brings both lines to **21/22** at move eight. Only 8.Na3 remains here.

## Different pieces after 4.bxa6

The two lines below retain different minor pieces. After 5.Qxe8 Qxe8 we searched them separately.

| Line | New Black wins | Coverage of White move six |
|---|---|---|
| 3...Ba6 4.bxa6 Nxa6 | 6.Na3 Qc6, 6.b4 Nb4, 6.f4 Nb4 | 16/19 |
| 3...Na6 4.bxa6 Bxa6 | 6.f4 Bxe2 | 12/19 |

For the first line, 6.b3, 6.Kd1 and 6.g3 remain. In the 6.b4 line alone the proof visits 4,170,430 states. A small number of gaps gives no reliable time estimate.

## Offline replay

Use Bash, GNU tools, SQLite development headers, C++23 and zstd on Linux. The second script checks the original coverage. The third verifies the full opening prefixes against two independent engines and removes only checked wins from the original list.

```bash
w=bench/deterministic/week
s=$w/routes/shallow
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/tools"
bash "$s/replay.sh" "$t/tools" "$t/baseline"
bash "$s/six/replay.sh" "$t/tools" "$t/baseline" "$t/check"
```

The [incremental replay](replay.time) took 31.95 seconds on a shared GB10. [Signatures](signed) give key, outcome relative to side to move, expanded count, distinct states, decisions and longest continuation in plies.

## Search record

Four GB10 hosts split the 18 distinct gaps for the two a6 plans. The [pilot](../../../recovery/strike/ten-g3/pilot/) targeted Black with cutoff four, profile 13, scale four and pruning six. [Search measurements](search.tsv) use the batch name followed by the move suffix after 3.Qa4, seven native pilot counters and GNU time fields (elapsed seconds, user seconds, peak RSS in KiB and exit code).

* Main used 49.2 million slots per gap.
* Focus tested Black replies at 6.45 million slots for four unresolved gaps. Best retried the three lowest disproof numbers per gap at 76.9 million slots. None closed directly.
* Sub and last split 8.b4 Kc8 by White reply as above.

[Completion records](finish.tsv) list the key, five native completion counters and three GNU time groups for completion, array replay and bitboard replay of the first history. Completion used six-piece tables as guidance. Replay needs no external data. Unsuccessful searches and unverified table hits confer no result.
