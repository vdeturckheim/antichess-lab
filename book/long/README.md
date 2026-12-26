# Replay the case studies

Run from the repository root on Linux with a C++23 compiler and Bash.

```sh
bash book/long/check.sh
```

[replay.cpp](replay.cpp) generates legal moves from the standard antichess start and matches SAN in [eleven November scores](games.txt). It checks the terminal side and enumerates every legal move at the selected decision points. The resulting 67 positions must match [choices](choices), including side, en passant and the halfmove clock. Each key is a game ID, the number of half-moves played before the decision, and the UCI move. To reproduce the selection from the [checksummed archive](../../bench/pareto/SHA256SUMS), run

```sh
zstdcat lichess_db_antichess_rated_2026-11.pgn.zst | awk -f book/long/extract.awk | diff - book/long/games.txt
```

We selected the games for instruction. Do not estimate success rates from this set. The [population analysis](../../bench/pareto/) uses the full eligible sample.

## What the proof files mean

[results](proofs/results) lists the key, winning color and exact output of the [independent replay checker](../../bench/hard-search/check-dag.cpp). The first field of that output is relative to the side to move. It is followed by unfolded nodes, distinct states, strategy choices, maximum height and maximum quiet run. The [White specialization](../../bench/fairy/white.sh) reverses the roles.

A stream contains only the winning side’s UCI decisions in traversal order. The checker reconstructs the opponent’s legal replies, terminal conditions and draw checks. Three files are intentionally empty. After the last knight offer in C3a6Awp0 every White reply immediately wins for Black, who never needs to choose a move. Each position is evaluated from its FEN without earlier repetition history. The 43 certificates include overlapping branches. [24 unclassified moves](unresolved) have no assigned result.

The guided native search tested both colors as needed. The initial runs used 2.5 million nodes per try for the teaching positions and 4 million for seventh moves in the c4 game. Selected follow-ups used larger budgets. The c4 certificate after Ba3 combines the game continuation and a separately searched Qxd2 defense. Replay is independent of search order and needs no external tables.

## The c4 boundary

After [1.c4 b5 2.cxb5 Na6 3.bxa6 Bxa6 4.e3 Bxf1 5.Kxf1 e6 6.b4 Bxb4](https://lichess.org/udpknRWV/12), five of 28 White moves have Black wins in this set.

| White | Black starts with | Unfolded nodes | Distinct states |
|---|---|---:|---:|
| [Na3](proofs/udpknRWV-12-b1a3.black.dag) | Bxa3 | 27 | 27 |
| [Bb2](proofs/udpknRWV-12-c1b2.black.dag) | Bxd2 | 729 | 621 |
| [Ba3](proofs/udpknRWV-12-c1a3.black.dag) | Bxd2 | 191 | 161 |
| [d4](proofs/udpknRWV-12-d2d4.black.dag) | e5 | 6,328 | 4,216 |
| [e4](proofs/udpknRWV-12-e3e4.black.dag) | Bxd2 | 15,134 | 12,095 |

The [chapter](c4.md) explains why both recaptures after 7.Ba3 Bxd2 lose. This experiment does not resolve 6.b4, the knight offer or [1.c4](../../proving-c4/).
