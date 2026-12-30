# Black replies after 1.c4 Nc6 2.b4

**2.b4 remains open.** The only legal reply is 2...Nxb4. This archive proves Black wins against 10 of the 22 legal White third moves. They are 3.a3, 3.a4, 3.Ba3, 3.d3, 3.d4, 3.e3, 3.e4, 3.Nf3, 3.f4 and 3.h4. The [other 12](open) are outside this set of wins. A single winning third move for White would rule out a Black win by 1...Nc6. These counts measure coverage within this archive.

The 10,599-node proof against 3.d3 starts with 3...Nxd3. Both 4.exd3 and 4.Qxd3 are covered. After the queen capture the winning reply is 4...g5.

## A single dependency after 3.h3

The following candidate Black strategy needs one more Black win. The replay reconstructs every White alternative at each fork from the rules.

```
3.h3   Nxa2   4.Rxa2 b5    5.cxb5 Rb8   6.Rxa7 Rxb5
7.Rxc7 Rxb1   8.Rxc8 Rxc1  9.Qxc1 Qxc8 10.Qxc8 d5
11.Qxe8 Nf6  12.Qxe7 Bxe7 13.f3   d4   14.d3
```

After 10.Qxc8, testing all 13 replies suggested advancing the d-pawn. It removes d7 as a capture and forces 11.Qxe8. The knight on f6 attacks the queen, and 12.Qxe7 Bxe7 leaves a smaller search. The alternative 13.e4 has a checked 15,889-node Black win. At 14.d3, White wins against 8 of 24 Black moves in this archive, namely ...Bd6, ...Bc5, ...Bb4, ...g5, ...h5, ...Nh5, ...Rd8 and ...Ne8. Other attempts include ...Ng4 and ...Rc8. The first [frontier](frontier) entry is the exact 14.d3 history. A White win there would refute this particular plan without settling 3.h3.

## Two different c-pawn questions

* **3.c5 after 2.b4 Nxb4.** Consider 3...Nxa2 4.Rxa2 Rb8 5.Rxa7 d6 6.cxd6. White wins after 6...cxd6 or 6...exd6 with 7.Rxb7. After 6...Qxd6 7.Rxb7 only 7...Qxh2 remains uncovered among the four replies. The 8.Rxc7 candidate leaves eleven deeper gaps. Three wins against ...Bxb7 transferred from the move order 6.Rxb7 Bxb7 7.cxd6 and survived both verifiers under both histories.
* **2.c5 immediately.** The [original audit](../cfive/) covers 14 of 22 Black replies for White. Here 2...d5 3.cxd6 Qxd6 has Black wins against 9 of 21 White moves. After 2...b5 3.cxb6 cxb6 the count is 4 of 21. The same proofs replay after ...d6 and ...b6 respectively, replacing compulsory en passant with an ordinary capture. The four histories represent two positions. Neither is resolved.

## Replay

From the repository root on Linux, use the [week build](../../) with a C++23 compiler. The two rule checkers validate the full histories and moves of every certificate. A fresh database and zero search steps reconstruct the four joined proofs and check each remaining gap list.

```bash
week=bench/deterministic/week
p=$week/recovery/b4-revisit
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$p/replay.sh" "$t/bin" "$t/replay"
bash "$p/replay.sh" "$t/bin" "$t/rebuilt" search
```

The final command reruns the 60 searches used in [provenance.tsv](provenance.tsv). Each row gives a job ID, source history and, for transfers, the destination history. The 149 retained seeds contain 190,667 replay nodes including repeated work. [Signs](signs.tsv) are relative to the side to move. Each +1 is a win and each -1 a loss.

[All 312 trials](trials.tsv) ran sequentially on one low-priority GB10 CPU thread. They used 370.53 summed wall seconds, 339.02 user CPU seconds and at most 885,760 KiB peak resident memory per search. Search totals exclude separate batch verification and assembly. Each search can be repeated with `jobs/split KEY TARGET SLOTS PROFILE SCALE DEPTH GAP_FILE` using columns 2–7. The native search reports expanded nodes, slots used, retained trees, deferred histories and elapsed seconds. A deferred history has no assigned outcome.
