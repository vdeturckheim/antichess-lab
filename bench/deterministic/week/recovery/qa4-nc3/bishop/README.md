# Eliminating three defenses to 11.Bxb2

```text
1.c4 Nc6 2.Qa4 d5 3.Qxc6 bxc6 4.cxd5 Qxd5 5.g4 Bxg4
6.Nc3 Qxa2 7.Rxa2 Bxe2 8.Kxe2 Rd8 9.Rxa7 Rxd2 10.Rxc7 Rxb2 11.Bxb2
```

Black has 13 legal moves. White can win with **12.Rxe7** against **11...Nf6**, **11...h5** and **11...h6**. Their certificates contain 44, 1,424 and 6,369 nodes. Each tree starts with Black to move after 12.Rxe7, so its sign is negative. The other ten choices remain unclassified by this test. This includes 11...g5 from the [original test](../).

Run from the repository root on Linux after the [week build](../../../). The script enumerates the legal moves and replays the compressed trees independently. Set `SEARCH=1` to repeat the three searches and compare the bytes. The CSV records list history, expansions, used slots, extracted subtrees, gaps and seconds.

```bash
SEARCH=1 bash bench/deterministic/week/recovery/qa4-nc3/bishop/replay.sh "$week_bin"
```
