# 8.b4 loses. What changes after 8.Ra1 Nc7 9.b4?

**8.b4 loses in antichess.** After 8.Ra1 Nc7 9.b4, White has verified wins against **17 of 22** legal replies in this screen. The other five are open. This does not establish that 9.b4 wins, that Black should play 8...Nc7, or that 1.c4 wins against 1...c6.

The [parent experiment](../) selected the same three moves in four searches. We checked the alternatives from this [full history](root).

```text
1.c4 c6 2.Nc3 b5 3.Nxb5 cxb5 4.cxb5 Qa5
5.Rb1 Qxd2 6.Kxd2 Ba6 7.bxa6 Nxa6

8  r . . . k b n r
7  p . . p p p p p
6  n . . . . . . .
5  . . . . . . . .
4  . . . . . . . .
3  . . . . . . . .
2  P P . K P P P P
1  . R B Q . B N R
   a b c d e f g h     White to play
```

Playing b4 immediately gives Black **8...Nxb4**. White must play 9.Rxb4, and Black can offer a second piece with 9...Rb8. The [complete proof](wins.zst) uses 68 nodes. After 8.Ra1 Nc7 the knight on c7 cannot take b4. This explains why the immediate refutation no longer works.

## Verified at three decisions

| Prior position | Legal moves tested | Verified wins for the responding side |
|---|---:|---|
| 7...Nxa6 | 24 | Black wins against 8.b4, 8.e3, 8.e4, 8.f4, 8.Nf3 |
| 8.Ra1 Nc7 | 24 | Black wins against 9.Nf3, 9.a4, 9.Kd3, 9.Ke1, 9.e4, 9.f4 |
| 8.Ra1 Nc7 9.b4 | 22 | White wins against every reply except the five still open below |

| Open Black reply | White candidate in the deeper trial |
|---|---|
| 9...Ne6 | 10.b5 |
| 9...Rd8 | 10.b5 |
| 9...f6 | 10.Nh3 |
| 9...g6 | 10.Nf3 |
| 9...g5 | 10.b5 |

The [28 verified trees](sign.tsv) have 72,606 nodes in total. Each row gives the complete key, a win for the player to move and a node count. [First replies](choices.tsv) give that player's selected move. [Open keys](open) include every unresolved choice at all three levels. Their counts overlap, so they provide no opening completion percentage.

## Offline replay and cold reproduction

With a [week build](../../../../) on Linux, Bash, GNU time, awk and zstd, run from the checkout root. Supply the build directory as `week_bin`. Replay regenerates all legal choices at the three selected positions, checks the trees against both the array and bitboard implementations and rejects an illegal move injected into the first strategy.

```bash
d=bench/deterministic/week/calibration-comparison/deep/extension/c6
t=$(mktemp -d)
bash "$d/replay.sh" "$week_bin" "$t/verified"
bash "$d/search.sh" "$week_bin" "$t/rediscovery"
```

The array and bitboard replay passes took 0.03 s and 0.06 s respectively, each with 7,680 KiB peak RSS. Discovery used [shared DFPN](../../../../alternatives/d5/) with profile 14, scale 4, no tables and a fresh search for each key. The 83 [measurements](search.tsv) cover 221,955,805 expansions and sum to 81.67 seconds of per-process wall time. Two low-priority processes shared one GB10 host with other work. Peak RSS per process was 719,360 KiB. The search script reruns these sequentially and compares all search counts and complete certificates.

Groups a1 and b1 screen every move with 1.3M and 2.6M slots respectively. Groups a2 and b2 retry eight selected White moves with 9.4M slots and all five remaining Black replies with 18.3M. The only additional complete result in the retries is **8.Nf3 e5**, a 50,049-node Black win. A positive or zero proof number without a replayed certificate has no outcome here.
