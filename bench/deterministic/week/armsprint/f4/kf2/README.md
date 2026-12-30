# Two nearly closed Black strategies after 6.Kf2

These are partial results in antichess. Neither strategy proves the opening, and an unresolved reply has no assigned outcome.

Follow 1.c4 b5 2.cxb5 d6 3.f4 g5 4.fxg5 Nc6 5.bxc6 e6 6.Kf2 Qxg5 7.Qc2 Qxd2 8.Bxd2 a6 9.Qxh7 Rxh7 10.Bh6. Of three Black captures, 10...Bxh6 and 10...Nxh6 lose to White. After **10...Rxh6 11.Nh3 Rxh3 12.gxh3**, this sample rules out six of the 18 legal Black moves by checked White wins, namely ...Rb8, ...d5, ...Be7, ...Bg7, ...Bh6 and ...Ne7.

* **12...Bb7 13.cxb7 Bh6 14.bxa8=K Bd2 15.Nxd2 e5** has Black wins on 26/27 legal White replies. Only **16.Nb1** remains. White wins after 16...Nf6 17.e4. Substituting 13...Rc8 leaves 14.bxc8=N as the one gap among five promotions. Substituting 14...e5 covers 17/21 and 15...c5 covers 22/27.
* **12...Nf6** covers 17/18 White moves. The remaining **13.e4** leads to 13...Nxe4 14.Bxa6, where ...Rxa6 and ...Bxa6 lose. After 14...Nxf2 15.Bxc8, Black loses with 15...Rxc8 and 15...Nxh3, the latter via 16.Bxe6 (15,656 states). The two candidates left are 15...Rxa2 and 15...Nxh1. Following 15...Nxh1 16.Bxe6, Black loses with ...fxe6. After ...Rxa2 Black wins against 17.Bxa2 while **17.Rxa2 and 17.Bxf7** remain open.

## Convergence after the exchanges

The following three continuations from 15.Bxc8 reach a common board. The late replay checks each complete history separately.

1. 15...Nxh1 16.Bxe6 Rxa2 17.Rxa2 fxe6
2. 15...Rxa2 16.Rxa2 Nxh1 17.Bxe6 fxe6
3. 15...Rxa2 16.Bxe6 Nxh1 17.Rxa2 fxe6

All three have checked Black wins against 5 of 13 replies. These include 18.Ra6, 18.Ra7, 18.Ra8 and the new compact strategies for 18.Ra5 (1,683,280 states) and 18.Nc3 (281,405 states). The remaining moves are Ra1, Ra3, Ra4, Na3, Nd2, b3, b4 and h4.

## Independent replay

Run from the repository root on Linux with Bash, C++23, SQLite development files and zstd. Both checks use full histories and require no endgame downloads.

```sh
week=bench/deterministic/week
d=$week/armsprint/f4/kf2
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/tools"
bash "$week/recovery/pawn/nh4/build.sh" "$t/tools" "$t/tools/white"
bash "$d/replay.sh" "$t/tools" "$t/tools/white" "$t/check"
bash "$d/late.sh" "$t/tools" "$t/late"
```

The archive carries 815 signed JSON strategies in trees.zst and three compact graphs. The coverage file records the legal denominator and missing moves at each selected parent. Repeated wins under different histories do not count as distinct board discoveries.

## Search and diagnostics

The bounded prefix splitter can be rebuilt using the included patch. The optional White regeneration needs local antichess endgame tables as search hints. Omit FRESH to start from the saved proposal.

```sh
bash "$d/build-split.sh" "$t/tools/jobs" "$t/split"
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
WDL=/path/to/tables FRESH=1 bash "$d/generate.sh" "$t/pilot" "$t/tools/white" "$t/redo"
```

The Black completions follow generate.sh with PILOT_SIDE=black, PILOT_SIGN=1 and the corresponding key and seed from a2a5 or b1c3. Fresh pilot arguments were 4 63600000 14 0 and 4 64600000 14 0 respectively. The .txt files preserve the raw measurements. Tables and search proposals supply no evidence until replay succeeds.

split.csv.zst records key, target, slots, profile, scale, height, expanded, used, kept, pending and elapsed. pilots.tsv records 22 selected trials with key, engine, side, sign, cutoff, slots, profile, scale, PN, DN, expanded, used, reused, table probes, known, elapsed seconds, user CPU seconds, peak KiB and exit status. Search budgets and capped runs cannot establish a draw.
