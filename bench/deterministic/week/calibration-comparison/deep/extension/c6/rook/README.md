# A rook sacrifice and two ways to capture on g3

The [queen study](../queen/) left 9...g5 open. Here we isolate one attempt after 10.b5 Nxb5 11.Ba3 Nxa3 12.Qa4 Nc2 13.Kxc2 Rd8 14.Qxd7 Rxd7 15.Kd2 Rxd2. White has lost its king. In antichess the game continues.

[Four counts](counts) describe separate positions. Each confirmed reply has its own complete proof. No row establishes the value after 9...g5.

| Position | Proven replies | Still open here |
|---|---|---|
| [15...Rxd2](anchor) | Black wins after 11 of 16 White moves | 16.Rb1, Rc1, Re1, a3, a4 |
| 16.Rc1 Rxe2 17.Nxe2 | White wins after 9 of 15 Black moves | 17...g4, a6, f6, h6, Kd8, Kd7 |
| 17...Kd8 | Black wins after 20 of 25 White moves | 18.Re1, Rc7, Rc8, Rb1, Ra1 |
| 17...Kd7 18.Nf4 gxf4 | Black wins after 23 of 24 White moves | 19.Rc6 |

After 16.Rc1 Black has two compulsory captures. White wins against 16...Rxa2. After 16...Rxe2 the bishop recapture loses, leaving only 17.Nxe2 as a winning attempt. The [full open histories](open) include 19.Rc6. There the only capture is 19...Kxc6. Searches starting with 20.Bb5 Kxb5 left multiple unsettled continuations. The same idea on c7 fails.

## One strategy refutes four move orders

Start after 17.Nxe2. The following lines reach the same position with White to move and the same quiet clock.

* 17...Kd8 18.Nf4 gxf4 19.Rc7 Kxc7
* 17...Kd7 18.Nf4 gxf4 19.Rc7 Kxc7
* 17...Kd8 18.Rc7 Kxc7 19.Nf4 gxf4
* 17...Kd7 18.Rc7 Kxc7 19.Nf4 gxf4

`5bnr/p1k1pp1p/8/8/5p2/8/P4PPP/5B1R w - - 0 20`

On 20.g3 Black must play 20...fxg3. On 20.g4 Black must play 20...fxg3 en passant. The board and clock agree once again. A continuation after either capture is 21.fxg3 Bh6 22.Bd3 f5 23.Bxf5 Bc1 24.Bxh7 Rxh7 25.Rxc1 Rxh2 26.Rxc7 Rxa2 27.Rxe7 Nxe7. The resulting RNP versus P endgame has a [standalone Black win](endgame.zst), with 8,333 distinct states and 2,743,738,937 nodes if expanded as a tree.

The [first verified root](targets) goes back to **17...Kd8 18.Nf4**. It covers every White alternative on move 19. Its proof has 22,783 states, 11,873 Black choices and 5,487,500,751 unfolded nodes. For the other three move orders the [proofs](dag.tsv) begin at the indicated White move on move 19. The verifiers check each full prefix separately and reject circular dependencies.

## Offline replay

From the repository root on Linux, use Bash, GNU time, awk, C++23, zstd and the week build dependencies. Use an existing week binary directory or build a fresh one. Neither replay nor the cold searches consults tablebases.

```bash
week=bench/deterministic/week
d=$week/calibration-comparison/deep/extension/c6/rook
t=$(mktemp -d)
CERT_NODES=2000000 bash "$week/build.sh" "$t/bin"
bash "$d/replay.sh" "$t/bin" "$t/check"
bash "$d/search.sh" "$t/bin" "$t/fresh"
```

Replay checks all 136 [JSON certificates](wins.zst) with the array and bitboard engines. It also replays the endgame in both DAG engines, then builds four strategies from the JSON proofs, [opening choices](paths) and endgame. The DAG engines independently replay the four strategies. The negative test deletes the ordinary capture on g3 while retaining the en passant branch. All four strategies must then report one missing choice. For reuse, see `$t/check/trees`, `$t/check/manifest` and `$t/check/forest`.

[JSON results](sign.tsv) give the opening history, sign for the player to move and tree size. [DAG results](dag.tsv) add distinct states, decisions and maximum continuation length. The manifest's 1 denotes an available certificate. Outcome signs are in the checked results.

The [33 selected cold searches](search.tsv) used the shared DFPN implementation at scale 4. On one shared GB10 host they expanded 176,101,876 nodes with 38.09 seconds of summed process wall time and a maximum of 770,560 KiB RSS. These figures exclude exploration, compilation, endgame generation and verification. The rerun checks deterministic counters and the exact JSON stream. [Stage times](times.tsv) record the assembly and verifier passes. A displayed 0.00 is below the timer's resolution.

To rediscover the four-piece exit with local antichess tables, set `WDL` to a colon-separated list of absolute directories containing the matching WDL and DTZ tables and their dependencies. The Rust guide selects a strategy and both independent verifiers replay it. The stored certificate is sufficient without external data.

```bash
bash "$week/recovery/strike/ten-g3/pilot/build.sh" "$t/pilot"
bash "$d/guide.sh" "$t/pilot" "$t/bin" "$t/endgame"
```
