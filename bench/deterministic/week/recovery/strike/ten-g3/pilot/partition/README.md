# Splitting a proposed antichess strategy into verifiable searches

**Black wins against 9.Ne2** on the [8...c5 line](../../../../../gpu/narrow/exchange/be6/). We reproduced the result three ways. The smallest proof here uses **122,988 states**, down **63.4%** from 336,367. The split strategy is larger. Its advantage is that we can retry a hard branch without starting over. This was useful in [a new refutation of 16.Nc3 after 9.Kc3](nc3/) and in [three White wins after 1...c6](white/). None of these results settles 1.c4.

Further tests use the same split. The [16.Bb5 audit](bb5/) accounts for 17 of 19 White choices after 15...Rh5. [16.Na3](na3/) brings the count to 18. The [31...h2 replay](h2/) checks every promotion, including promotion to king. Both use complete opening histories.

## From a proposal to a proof

The [pilot](../) found a plan for Black after **9.Ne2 Qc7 10.f4 Qxf4 11.exf4 e5 12.fxe5 Bd6 13.exd6 Ne7 14.dxe7 Kxe7 15.Nd4 cxd4 16.Ke2 d5 17.cxd5**. The 6,255 paths in [the plan](seed.zst) include proposed five-piece exits. Attempts to finish the entire strategy had already used 58.3 million steps and another 87.7 million on resumption without closing it.

1. [partition.cpp](partition.cpp) follows legal moves from the full history, including promotions to king. It keeps the suggested move for the side trying to win and enumerates **every** legal opponent reply. A missing opponent path becomes a fresh search obligation. It stops descending at a proposed exit, a missing subtree, a depth bound, or a decision with sufficiently few remaining plan lines.
2. We assign the heaviest remaining job to the worker with the smallest sum of assigned line counts. Each [job](jobs) records a zero-based worker, the full move history, the required outcome relative to the side to move and the number of plan lines. These are disjoint histories. Transpositions can still repeat work across jobs.
3. [work.sh](work.sh) tries successively larger searches. It saves only locally replayed move streams. A zero search exit alone cannot establish a result. Check the pending list even when the script finishes normally.
4. [merge.sh](merge.sh) checks the assignments, verifies every stream, joins the strategies and requires the array and bitboard verifiers to agree again on the original history. They enforce compulsory captures, terminal wins, repetitions and the quiet-move clock. They read no tables. [connect.sh](../../../../../gpu/narrow/exchange/connect.sh) checks the earlier branches back to 9.Ne2. No estimate, table score or unclosed cycle counts as a proof.

## Results

| Strategy | 17th move | States after 17.cxd5 | States after 9.Ne2 | Black choices after 9.Ne2 | Longest line after 9.Ne2, plies |
|---|---|---:|---:|---:|---:|
| [Earlier hand split](../../../../../gpu/narrow/exchange/be6/results.tsv) | Be6 | 288,033 | 336,367 | 186,722 | 140 |
| [Automatic split](split.tsv) | Be6 | 311,580 | 359,894 | 198,578 | 126 |
| [Direct, rank 0](direct.tsv) | d3 | 102,431 | 152,808 | 73,233 | 130 |
| [Direct, rank 1](better.tsv) | d3 | 71,427 | 122,988 | 58,557 | 116 |

With a limit of 1,100 lines, the four ranks got 25, 21, 20 and 21 jobs. Their assigned line counts differed by one. Of the 87 jobs, 82 passed the first profile, four the second and one the third. Worker seconds including their own checks were 22.33, 11.37, 24.38 and 22.48. The [separate assembly runs](replay.time) took 4.47 s for the 17.cxd5 parent, then 2.81 s to connect to 9.Ne2. The last two timing rows give the same connection step for the direct proofs. These exclude obtaining the seed, compilation, transfer and orchestration. None is a time to discover the whole opening. No minimality claim is made.

## How much do local endgames matter?

We held the 17.cxd5 history, profile 13, scale 6, 39.6 million slots, 7.4 million completion steps and three-piece exit fixed. Larger tables can still guide pruning through six pieces. Each entry gives wall seconds to checked proof or to exhaustion, measured once per setting on shared Linux GB10s. This is a **native CPU search** experiment.

| Worker | Local files, confirm | Common 714 WDL files | Selected WDL files, thin |
|---|---|---|---|
| [0](rank0/controls.tsv) | win 17.73 | open 14.66 | 746 files, win 9.79 |
| [1](rank1/controls.tsv) | win 9.92 | open 10.68 | 746 files, win 7.35 |
| [2](rank2/controls.tsv) | open 22.69 | open 11.63 | 755 files, win 12.62 |
| [3](rank3/controls.tsv) | open 21.96 | open 11.85 | 740 files, open 16.03 |

With [identical two- through four-piece files](common.sha256) all four expanded exactly **36,404,502** nodes, with PN 1,222 and DN 779,898. Adding the same 32 five-piece names on ranks 0 and 1 gave **21,064,238** expansions and a 77,262-state strategy on each. Rank 2 succeeded with the selected set even though it failed with its larger local collection. Extra pruning information can change the order and shape of a bounded search. This one target was selected after a failure. It cannot justify dropping larger tables in general.

The initial `direct` rows vary the profile and budget. The `confirm` rows use the same search options with each worker's usual directories. Each rank includes its WDL filename inventory and pilot binary digest. The controlled `matched` and `thin` rows expose only the indicated WDL files, with no DTZ. The thin sets use rank 1's five-piece names on ranks 0 and 1 and its five- and six-piece names where locally present on ranks 2 and 3. The broader local runs also allow differences in completion data and builds. Only the common set has content hashes here.

## Reproduce on Linux

From the repository root with Bash 5, C++23, zstd, SQLite headers and GNU utilities, replay without any external tables or a GPU.

```bash
week=bench/deterministic/week
p=$week/recovery/strike/ten-g3/pilot
d=$p/partition
t=$(mktemp -d)
bash "$week/build.sh" "$t/tools"
bash "$week/recovery/pawn/nh4/build.sh" "$t/tools" "$t/white"
bash "$d/test.sh" "$t/tools" "$t/black-test"
bash "$d/white/replay.sh" "$t/white" "$t/white-test"
bash "$d/nc3/replay.sh" "$t/tools" "$t/nc3-test"
```

The [test](test.sh) regenerates all 87 assignments, checks malformed inputs and an incomplete worker index, then compares all three reconstructed strategies to the recorded verifier summaries. The [timing](test.time) includes compilation of the partitioner. Each verifier row is history, outcome, unfolded nodes, distinct states, winner choices and maximum continuation in plies.

For new searches, follow the [pilot setup](../) for Rust, GNU time and local antichess tables. Set `WDL` to colon-separated absolute directories. Example for one worker and one controlled trial follows.

```bash
bash "$p/build.sh" "$t/pilot"
rank=1
bash "$d/control.sh" "$t/pilot" "$rank" thin "$t/control"
bash "$d/work.sh" "$t/pilot" black "$d/jobs" "$rank" "$t/search-$rank"
```

Repeat the worker command for ranks 0 through 3, collecting each result directory as `rank0` through `rank3` below a common path. To assemble the archived set use the following command. Replace the second `"$d"` argument after the jobs file with that path for a fresh run.

```bash
key=$(cut -f1 "$d/seed.tsv")
bash "$d/merge.sh" "$t/tools" black "$key" 1 "$d/jobs" "$d" "$t/assembled"
```

Each rank's `cost` columns are job number, profile tuple, exit code, seconds and peak process KiB. The tuple gives exit piece count, DFPN profile, scale, slot limit and maximum pruning piece count. Exit 2 means the pilot failed, 3 means completion failed. Treat all failures as open. The `timing` files are seconds, peak KiB and exit code. Local table files stay outside the repository.
