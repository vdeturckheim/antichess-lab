# White wins after either 19...h6 or 19...h5

From [the position after 16...Ne7](../../root), play **17.g4 Kb4 18.Kxb4 Rhd8 19.g5**. This certificate covers two Black replies. It says nothing about other replies to 19.g5 or the value of 1.c4.

* After **19...h6**, White captures on h6 normally.
* After **19...h5**, White captures on h6 en passant.

In both cases **20.gxh6 gxh6 21.f4 exf4 22.exf4** reaches the same position. Each verifier starts from the full history in [manifest](manifest), including Black's different pawn pushes. The same White choices work for both histories.

```text
2rr4/p1p1n3/7p/8/1KP2P2/P7/R6P/2B3NR b - - 0 22
```

## Finding the continuation

The first search of all 23 Black replies to 22.exf4 reached four pieces or fewer in 21 branches. We used a 10,500,000 slot budget per reply with profile 16, scale 4 and split depth 4. The two remaining branches needed different plans.

* **22...Ng8 23.Bd2 Rxd2 24.Rxd2** removes one of Black's rooks.
* **22...Rd2 23.Bxd2 Ng8 24.Ka5 Nf6 25.Kb6 axb6 26.Nf3** offers White's king. Its capture is legal in antichess. Two difficult continuations needed the same change. Against **26...Nh7**, we replaced 27.Ba5 with **27.Rd1**. Against **26...h5**, we replaced 27.c5 with **27.Rd1**. This removed all three outstanding positions with more than four pieces.

[probes.tsv](probes.tsv) records selected move comparisons. Append the UCI suffixes to the first manifest key plus `g5h6g7h6`. Each round used a fresh 74,600,000 slot table shared within the round, four-piece exits, profile 16 and scale 4. Reuse depends on order. These exploratory scores carry no proof weight.

| Round | Moves | Slots per probe | Split depth | Expansions | Wall time (s) | Peak RSS (KiB) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| first | 23 | 2,660,000 | 2 | 7,316,166 | 3.10 | 691,200 |
| s26 | 17 | 1,660,000 | 2 | 15,044,842 | 6.58 | 852,480 |
| alt27 | 54 | 1,780,000 | 3 | 39,391,478 | 17.49 | 1,443,840 |

The two 27.Rd1 probes required 1,392,952 and 5,524 new expansions respectively in the recorded order, first against ...h5 and then against ...Nh7. Other search rounds, donor discovery and failed attempts are excluded from these measurements.

## Independent replay

Both the mailbox and bitboard verifiers accepted both full prefixes. For each history, [sign.tsv](sign.tsv) records the White win, 37,653,005,757,754,438,258,264 unfolded positions, 5,995,644 distinct states, 3,786,292 White choices and maximum depth 236 plies. The unfolded count includes repeated subtrees and is unrelated to the amount of search. The compressed strategy occupies 4,663,381 bytes.

From the repository root on Linux, the replay needs zstd and the two native checkers. It requires no tablebase.

```bash
week=bench/deterministic/week
d=$week/recovery/strike/ten-g3/e5/ka5/g5-replies/h-pawn
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/replay.sh" "$t/white"
```

## Rebuilding the move stream

[donors.zst](donors.zst) contains 79,439 candidate move histories, including the selected moves recovered from earlier work. The selector rebuilds [plan.zst](plan.zst) with 26,345 White choices and 3,783 unfilled endgame positions. Of these, eight have two pieces, 984 have three and 2,791 have four. The completion step uses locally supplied antichess WDL and DTZ files, then compares the generated moves against [strategy.zst](strategy.zst). See [table hashes](../../next/tables.sha256). No table files are included.

```bash
export WDL=/path/to/local/antichess/tables
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/../../nf4-study/rooks/build-derive.sh" "$t/pilot" "$t/derive"
bash "$d/rebuild-plan.sh" "$t/derive"
bash "$d/regenerate.sh" "$t/pilot"
bash "$d/replay.sh" "$t/white"
```

[guide.tsv](guide.tsv) is the raw completion record. [stats.tsv](stats.tsv) measures one completion on a single CPU thread and then both prefixes together for each verifier. Completion took 88.97 seconds and peaked at 2,411,904 KiB. Mailbox replay took 14.82 seconds and bitboard replay took 76.70 seconds. These timings start from the stored plan and exclude discovery.
