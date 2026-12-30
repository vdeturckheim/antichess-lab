# 22.g6 wins after 21...Ne7

Both independent verifiers accepted the [merged certificate](compact/merged.zst) under three full opening histories in the [2.Qc2 line](../). It contains **8,992,870 distinct states and 5,580,814 White decisions**. The longest continuation takes 232 plies. No tablebase is needed for verification.

| Decision | Black replies | White strategy |
|---|---:|---|
| 22.g6 | 2 | A direct win against 22...Nxg6. Play 23.Bh6 against 22...hxg6. |
| 23.Bh6 | 1 | Black must take with 23...gxh6. |
| 24.c5 | 16 | Fifteen direct wins. After 24...Nd5 the only legal move is 25.exd5. |
| 25.exd5 | 13 | Twelve direct wins. After 25...a5 White must take with 26.Kxa5. |
| 26.Kxa5 | 11 | All eleven replies lose. |

The 35 separate streams contain 49,587,835 states counted once per stream. Four small CUDA trees add 74 visits. [Joining the decisions](merge.sh) chooses a White move at each shared board, preferring a shorter maximum continuation. A different move can change the path and the draw clock. Both verifiers therefore start again from the actual opening history. The merged strategy has about 82% fewer stored states. This measures compression only.

On one Linux GB10 worker the merge took [94.03 s](compact/merge.time). Array and bitboard replay took [10.90 s](compact/verify.time) and [45.97 s](compact/verifybits.time). The timing files report elapsed seconds and peak resident KiB. These costs exclude discovery.

## Discovery in stages

After [21.Bxd2](../next/) **21...Ne7 22.g6**, White wins against **22...Nxg6**. Against **22...hxg6**, the proposed continuation is **23.Bh6 gxh6 24.c5**. After 23.Bh6 Black must capture on h6. At move 24 the certificates prove White wins against **15 of 16 Black replies**. The remaining reply is **24...Nd5**. After **25.exd5**, two of the thirteen Black replies are also proven White wins here, **25...e4** and **25...g5**.

That left eleven replies to 25.exd5 for follow-up. **Both CUDA and CPU subsequently verified White wins against 25...c6, 25...Rb8, 25...Rd8 and 25...Rf8**. This brought the count to 6 of 13 after 25.exd5. The seven outstanding replies were 25...a5, 25...a6, 25...Ra8, 25...Re8, 25...Rg8, 25...Rh8 and 25...h5. The [other knight move](../nf4-study/) follows a different strategy.

## Evidence

The [18 histories](manifest) start at the initial position. Every White choice in each stream was replayed against all Black replies with both the array and bitboard checkers. [Results](sign.tsv) sum to 7,287,968 states and 4,560,057 decisions across the separate streams. A shared position in different streams counts once per stream.

Search used repeated native DFPN runs sharing a transposition table across related positions. When a run reached its budget, it exported solved continuations and unresolved subpositions for another round. A second pass combined paths by position and chose a candidate avoiding cycles. The largest remaining difficulties included late king promotions after 25...Ra8, 25...Re8 and 25...Rg8. A separate 25...h5 completion stopped at a missing guide result after 10,957,088 guide steps. No game outcome follows from that failure.

[Measurements](stats.tsv) cover completion from the supplied plans and verification on one Linux GB10 worker. Summed wall times were 119.35 seconds for completion, 7.92 seconds for the array checker and 40.30 seconds for the bitboard checker. These exclude exploratory search and build time.

## Replay without tables

Run from the repository root on Linux with Bash and Zstandard.

```sh
week=bench/deterministic/week
d=$week/recovery/strike/ten-g3/e5/ka5/knight-ends
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$d/compact/replay.sh" "$t/white" "$t/win" --all
# Optional replay of the first eighteen individual streams
bash "$d/replay.sh" "$t/white"
```

## Optional regeneration of the first batch

The archived plans contain the chosen prefixes before table-guided completion. With compatible local antichess WDL and DTZ files matching the [previous inventory](../next/tables.sha256), regenerate the explicit moves and compare them with the checked streams.

```sh
export WDL=/path/to/local/tables
PILOT_CACHE=1 bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/regenerate.sh" "$t/pilot"
```

## A shorter win after 25...Rb8

**26.Kb5 Rxb5** offers the non-royal king. The only legal Black move takes it. The CUDA strategy continues **27.c6 Rxd5 28.f4 exf4 29.Rd2 Rxd2 30.Ne2 Rxe2 31.Ra1 Rxh2 32.Ra2 Rxa2 33.a4 Rxa4**. White wins by stalemate. The only remaining White piece is the pawn on c6. Black’s c7 pawn blocks it and both capture squares are empty. Both rule checkers accepted the [17-node witness](checked/device.tsv). The [CPU strategy](checked/host.tsv) starts with 26.a4 and has 19 nodes. This comparison does not establish minimality.

Use the [frontier test](frontier.sh) to regenerate the legal replies to 22.g6, 24.c5 and 25.exd5, check the forced captures and replay the eight additional trees. It produces `remaining` with seven exact histories. The 18 earlier wins require the separate replay above.

```sh
bash "$d/frontier.sh" "$t/bin" "$t/coverage"
```

The [CPU](checked/cpu.csv) used 33.3 million slots, profile 14, scale 6 and depth 1. The [GPU](checked/rounds.tsv) used 48 million slots with counter128. Each found the same four outcomes among eleven histories. This was a discovery pass with unequal budgets. [Provisional numbers](checked/scores.tsv) from the seven misses are scheduling data. A further [table-guided trial](checked/early.tsv) with four-piece exits, six-piece pruning, 39 million slots and profile 16 at scale 4 exhausted its budget on four moves. No outcome follows.

[The next queue](focus.sh) splits the seven histories across four ranks. Use an engine built by the pilot command above and a separate directory per rank. Three sets of search parameters allow changes of strategy after a failed attempt. A completed queue alone provides no proof. Each successful move needs a verified stream.

```sh
nice -n16 bash "$d/focus.sh" "$t/bin" "$t/pilot" "$t/queue" "$rank"
```

## Finishing the seven remaining lines

Six replies yielded [direct strategies](later/). Against 25...a6 White plays 26.Kb5. Against 25...Ra8, ...Rg8 and ...Rh8 the pawn advances to d6. Against 25...Re8 White plays 26.f4, and against 25...h5 White plays 26.c6. The [other eleven strategies](after-a5/) start after 25...a5 26.Kxa5. These positions were distributed by legal move across four GB10 workers. The [second queue](a5.sh) used profile 13 at scale 10 and 40 million slots for these eleven cases.

The move directories include search logs, plans, completion statistics, results and stage timings. The first completion attempts against ...Re8, ...Rg8 and ...Rh8 stopped at an 18 million step limit. [Resuming from the stored plan](deepen.sh) on other workers with a 74 million limit succeeded in 16.42, 16.28 and 17.90 million steps respectively. The local table inventories differed, so these runs do not isolate the effect of the added budget.

The [additional archive](extras.tar.zst) contains streams 19–24 in byte order of the move directories under `later`, then 25–35 in byte order under `after-a5`. Check the individual proofs, regenerate the legal move sets and rebuild the single proof with the following commands.

```sh
bash "$d/assemble.sh" "$t/bin" "$t/white" "$t/parts"
bash "$d/merge.sh" "$t/white" "$t/merged"
cmp "$t/merged/verify.tsv" "$d/compact/verify.tsv"
zstd -qdc "$d/compact/merged.zst" |cmp - "$t/merged/candidate/1.dag"
```

To rerun the four-way split with a local pilot and tables, use a fresh path for each rank from 0 to 3.

```sh
nice -n16 bash "$d/a5.sh" "$t/bin" "$t/pilot" "$t/a5" "$rank"
mkdir "$t/from-plan"
cp "$d/later/c8e8/request.tsv" "$t/from-plan/"
zstd -qdc "$d/later/c8e8/plan.zst" >"$t/from-plan/plan"
bash "$d/deepen.sh" "$t/pilot" "$t/from-plan" "$t/retry"
```
