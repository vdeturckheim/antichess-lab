# Black's choices after 7.axb3 and 8.Na3

These are two ways into the same position after **1.c4 b5 2.cxb5 d6 3.Qa4**.

* 3...Na6 4.Qxa6 Bxa6 5.bxa6 Qb8 6.b3 Qxb3 7.axb3
* 3...Ba6 4.Qxa6 Nxa6 5.bxa6 Qb8 6.b3 Qxb3 7.axb3

At this checkpoint, White had verified strategies against **12 of 18** Black moves under both histories. [Two further wins against 7...Rc8 and ...h6](../rc8/complete/) bring the count to 14. Black still has four candidates here, 7...c5, ...Kd7, ...Kd8 and ...f6.

| White response | Black moves it defeats |
|---|---|
| 8.d4 | ...Rb8, ...e5 |
| 8.e4 | ...d5, ...e6, ...f5 |
| 8.f4 | ...g5, ...g6 |
| 8.g4 | ...h5, ...Nh6, ...Nf6 |
| 8.Nc3 | ...c6 |
| 8.Nf3 | ...Rd8 |

The largest of these strategies is **8.Nf3** against 7...Rd8. It covers 3,366,268 states with a maximum continuation of 198 plies. The four-piece pilot yielded a complete strategy after endgame completion. Two other trials using five- and six-piece cutoffs proposed strategies but failed during completion. Only the independently replayed result counts.

## Why Kc8 cannot simply be reused

After 7...Kd7, [8.b4 loses to 8...Kc8](../six/). After **8.Na3**, however, White wins against **8...Kc8 with 9.Nb5**. The knight can sacrifice itself on c7 in the resulting strategy. White also beats 8...Rb8 with 9.d4, ...d5, ...f5 and ...Nf6 with 9.e4, ...g5 with 9.f4, and ...h5 and ...Nh6 with 9.g4.

This leaves 14 of 22 Black moves unclassified at 8.Na3. Against **8...Kc6**, Black wins on 18 of 21 White replies. Only **9.Nb5, 9.b4 and 9.Kd1** remain in that plan. The search for Black after 9.Nb5 stopped without a usable strategy. A separate White search also lacked a complete certificate. This is no verdict on 8...Kc6, 8.Na3, 3.Qa4 or 1.c4.

## Independent replay

Use C++23, Bash, GNU tools, zstd and SQLite development headers on Linux. No tablebase is required.

```bash
w=bench/deterministic/week
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$w/routes/shallow/a6/replay.sh" "$t/week" "$t/white" "$t/run"
```

[Replay](replay.time) took 50.63 seconds on a shared GB10. It regenerates the three sets of legal choices, checks each certificate twice per history, compares the [White](white.sign) and [Black](black.sign) signatures with the stored results and writes the remaining moves into seven.left, eight.left and nine.left. The two histories share each certificate. The 76 checked histories represent 38 strategies.

## Measurements

[Search rows](search.tsv) use the [same format as the preceding study](../six/). Four GB10 workers ran the native pilot with profile 13, scale four, cutoff four and pruning six. Groups sev and na3test screen Black replies at moves seven and eight respectively. Groups sevenw, w7alt, w8 and nb5 search for White refutations. Group wide8 here contains the 21 replies to ...Kc6. A failed run exhausts a particular search method or budget. It never certifies the other side.

[Completion rows](finish.tsv) measure the 38 successful inputs. The ...c6 and ...Kc8 refutations were originally completed from the position after White's chosen move, so the archived streams prepend that move and replay from the position immediately after Black's move. Other rows start at the archived root. Elapsed times exclude unrelated runs on the same machines.
