# Two 13.Bh3 problems after 6.a3

Both [histories](../thirteen) are still open. They share the starting moves 1.c4 b5 2.cxb5 d6 3.Qa4 Nc6 4.bxc6 Nh6 5.Qxa7 Rxa7 6.a3 Rxa3 7.bxa3 Bh3. Each row counts independently checked wins for the specified side. Parent and descendant counts overlap.

| Row | Verified wins | Missing moves for this strategy |
| --- | --- | --- |
| B14 after 8.Nxh3 … 12...Qc8 13.Bh3 Qxh3 | Black 12/14 | 14.Rg1, Rf1 |
| B15 after 8.gxh3 … 12...Qh4 13.Bh3 Qxg4 14.Bxg4 Be7 | Black 19/22 | 15.Bh3, Bh5, h3 |
| W14 after 14.Rg1 | White 1/2 | 14...Qxa3 |
| W15 after 14...Qxa3 15.Nxa3 | White 10/13 | 15...Ng4, Ng8, Bg7 |
| W16 after 15...Ng4 16.Rxg4 | White 10/13 | 16...Kg8, Bg7, Bh6 |

The simplest check against a false shortcut is **14.Rg1 Qxh2 15.Rg4**. White wins in a 51-node tree. On the other reply **14...Qxa3 15.Nxa3 Kg8**, White wins via 16.Rxg8 Nxg8 17.f4. The strategy has 1,362,161 distinct states, 868,964 choices and a longest continuation of 168 plies. A White win against all three remaining 15th moves would eliminate the earlier 12...Qc8 choice for Black because 13...Qxh3 is forced. It would leave other move-12 choices.

## Replay

Run from the repository root on Linux with C++23, SQLite and zstd. The archived proofs need no tables.

```bash
week=bench/deterministic/week
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$week/recovery/pawn/nh4/build.sh" "$t/bin" "$t/white"
bash "$week/routes/shallow/bishop/replay.sh" "$t/bin" "$t/white" "$t/checked"
```

The replay checks 98 trees with both move generators, joins them with [three move streams](sources), then independently verifies every complete reply from its own prefix. [Verified rows](verified) give history, availability, expanded nodes, distinct states, choices and height. See [all missing histories](missing) and [replay cost](replay.time) in seconds elapsed, CPU seconds, peak KiB and exit status on a shared GB10.

## Search

The [prefix-aware splitter](../../merge/nf3/next/) supplied the small trees. In particular, ac2s initially got 9/22 in B15. Targeting the 13 remaining siblings at 13.4M slots each found ten more. [Split records](splits.tsv) give label, side, slots, profile, scale, split height, history, expansions, slots used, trees, pending histories and elapsed search seconds.

The [pilot](../../../recovery/strike/ten-g3/pilot/) used six-piece pruning and finish-small with reset depth 14, deferred missing positions enabled and a 72M step cap. The five-piece plan fw2 after 16...Nxg8 deferred 270 positions after 10,065,358 steps. Instead, nine four-piece searches closed the separate holes in that line (xx1, xx3, dd1–3, la1, mp2–3, alt2). Their completed DAGs and the small trees were joined at 15...Kg8. The separate mt2 and pe2 streams handle 16...Kg6 and 16...h6. Only complete, replayed results count.

[Pilot records](pilots.tsv) give label, side, key, cutoff, slots, profile, scale, PN, DN, expansions, slots used, elapsed and CPU seconds, peak KiB, pilot exit status, completion seconds, steps, states and choices. Missing completion counts mean no complete stream. Search depends on local WDL and DTZ coverage and may find a different strategy.
