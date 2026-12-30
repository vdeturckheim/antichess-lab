# Three Black plans against 3.Qa4

**No verdict on 3.Qa4.** From 1.c4 b5 2.cxb5 d6, Black still needs wins against nine White third moves. This experiment tests three of the remaining replies to 3.Qa4. A win on any one whole reply would remove that White option. Every move listed below is antichess, with compulsory captures and non-royal kings.

## Seven positions after 3...Nc6

The [earlier census](../../armsprint/census/) proves a Black win against **4.Qxa7**. Against the remaining **4.bxc6**, try **4...Nh6 5.Qxa7 Rxa7**. The first 8.6M-slot split proved Black wins against 14 of 19 White moves. Searching its five missing moves separately at 25M slots closed **6.Nc3, 6.Na3 and 6.g4**. That leaves **6.a3 and 6.h3**. The proposed Black strategy covers every deviation except [seven specific histories](open.tsv) under these two moves.

| After 5...Rxa7 | Black wins on White move 13 | Open |
| --- | ---: | --- |
| 6.a3 Rxa3 7.bxa3 Bh3 8.Nxh3 | 15/16 | 13.Bh3 |
| 6.a3 Rxa3 7.bxa3 Bh3 8.gxh3 | 22/23 | 13.Bh3 |
| 6.h3 Bxh3 7.Rxh3 Rxa2 8.Rxa2 | 10/15 | 13.Kd1, f3, f4, g3, g4 |

The two bishop moves have identical notation on **different boards**. One follows 12...Qc8 and the other 12...Qh4. The [three full prefixes](thirteen) define those counts. The first line initially used 12...Qd7, which lets White capture and then promote. Searching all 18 Black moves at that point instead uncovered 12...Qc8. A separate search against 13.e4 closed that reply. A win on all seven remaining histories would refute 3.Qa4, assuming the combined root passes both checks. A White answer beating this particular plan would leave Black alternatives.

## Share two captures across 3...Na6 and 3...Ba6

After **4.Qxa6** the other Black minor piece captures on a6. After **5.bxa6** the board agrees in the two move orders. Black plays **5...Qb8**, offering the queen on the b-file.

* Black wins on 18/19 replies. In particular **6.b4 Qxb4** now has a complete strategy. The branch through 7.Na3 Qxa3 8.Bxa3 uses a 107,456-node proof. Replaying from 6.b4 gives 86,429 distinct states, 38,034 decisions and at most 50 further plies.
* After **6.b3 Qxb3 7.axb3 Kd7**, 20/22 moves lose. **8.Na3 and 8.b4** remain. These are the only two missing positions per history under 4.Qxa6.

After **4.bxa6**, the other Black minor piece can again take on a6. White then has two replies.

* **5.Qxa6 Rb8** reaches the same board in both move orders. Black beats 6.Qxa7. On **6.Qxd6 cxd6** Black covers 18/19. The last move **7.b4 Rxb4 8.Bb2 Rxb2** leaves only 9.Na3 and 9.Nc3 out of 17.
* **5.Qxe8 Qxe8** keeps different Black minor pieces alive. Black covers 11/19 under 3...Na6 and 13/19 under 3...Ba6. The two histories need independent work.

The resulting [list of missing histories](open.tsv) has 12 entries for 3...Na6, ten for 3...Ba6 and seven for 3...Nc6. Local denominators overlap along the tree.

## Replay and search

From the repository root on Linux with C++23, Bash, SQLite headers and zstd, use

```bash
week=bench/deterministic/week
d=$week/routes/shallow
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/tools"
bash "$d/replay.sh" "$t/tools" "$t/check"
bash "$d/retry.sh" "$t/tools" "$t/check" "$t/rerun"
```

Replay decodes [267 winning trees](trees.zst) and reuses 108 beneath the other capture order. Both independent engines sign all 375 complete histories. The script reconstructs the three partial strategies, compares every missing key and FEN, then regenerates all legal replies at the [selected decisions](expected). Both DAG checkers verify all complete reply strategies. [Replay timing](replay.time) gives elapsed seconds, user CPU seconds, peak KiB and exit code on a shared GB10. The optional last command repeats the search after 8.Bxa3 and checks the compressed choices against the archive.

The [native search records](search.tsv) include the opening screen and selected follow-ups. Each row gives batch, target side, slots, profile, scale, split height, key, expansions, slots used, extracted trees, pending histories and search seconds. Use the [prefix-aware splitter](../merge/nf3/next/) as `bin/split KEY SIDE SLOTS PROFILE SCALE HEIGHT PENDING`. The first 644 searches covered all 90 open Black replies in the nine unresolved rows, followed by 554 open White fourth moves from the same checkpoint. None closed its starting position in that pass. They used 1,768,819,270 expansions and 410.67 summed search seconds on up to three low-priority CPU threads. Timing excludes separate checks. A pending count carries no result. No live database or tablebase is required for these experiments.
