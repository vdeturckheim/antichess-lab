# A bishop wins where a queen loses

**White wins against 9...Kd7 in this antichess line.** After 10.cxd7 the proof covers all 16 legal Black replies. The [earlier search](../qa4/) found a winning queen promotion against 10...Re8 but left the rook offer on c8 open. The new proof answers 10...Rc8 with **11.dxc8=B**.

```
1.c4 Nc6 2.Qa4 b5 3.Qxb5 Nb4 4.Qxd7 Bxd7
5.Na3 Nxa2 6.Rxa2 Bb5 7.cxb5 Qxd2 8.Kxd2 c6
9.bxc6 Kd7 10.cxd7 Rc8 11.dxc8=B
```

The queen and rook promotions on c8 lose. The bishop promotion defeats all 12 replies. This proof does not settle the knight or king promotions.

## The last three replies to the bishop

| Black reply | White strategy in the proof | Nodes after Black's reply |
|---|---|---:|
| 11...a6 | 12.Bxa6 and if 12...h6 then 13.Nb5 | 17,529 |
| 11...f6 | 12.Ba6 | 14,890 |
| 11...f5 | 12.Bxf5 | 20,359 |

After 11...f5 the expensive continuation ran through 12.Bxf5 e6 13.Bxh7 Bxa3 14.bxa3 Rxh7 15.Rb2 Rxh2 16.Rxh2. Two earlier choices for White avoided several long, unresolved pawn endings. The strategy plays **17.g4** against 16...a6 and **17.Rh6** against 16...Ne7. We found both by searching alternatives at earlier White decisions and retaining the already verified replies elsewhere. The proof from 10...Rc8 contains 61,745 nodes.

## What remains after 9.bxc6

[Eleven of the 17 legal replies](siblings.sign) have complete White wins. The replies are a5, a6, Rb8, Rc8, Rd8, e5, e6, Kd7, Nf6, Nh6 and h6. The three largest certificates are 9...Kd7 (88,099 nodes), 9...h6 (32,768) and 9...a6 (27,562). The [six open replies](open.txt) are **Kd8, f5, f6, g5, g6 and h5**. The counts do not establish an outcome for 9.bxc6, 2.Qa4 or 1.c4.

## Replay and reproduce

From the repository root on Linux with Bash, gzip, awk and a C++23 compiler run

```sh
bash bench/deterministic/week/alternatives/rc8/verify.sh
bash bench/deterministic/week/alternatives/rc8/rerun.sh /tmp/rc8-new
```

The first command replays [all 148,977 proof nodes](siblings.tsv.gz) with two independent rule implementations. It compares signs and node counts and checks the partition of all legal ninth moves. Each proof includes the full opening history.

The second requires a new directory. It repeats [84 selected native searches](attempts.csv), imports the 10...Re8 proof and nine already verified bishop responses from the earlier study, recombines complete strategies, then checks the resulting outcomes with both verifiers. These jobs recorded 794,765,341 expansions in total. The recorded seconds are individual search times under load. They exclude exploratory jobs, earlier proofs, composition and final replay.
