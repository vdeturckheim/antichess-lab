# Direct coverage after 1.c4

**1.c4 remains unresolved.** Four complete White strategies passed independent replay from the 20 positions after Black's first move. These wins agree with the [earlier survey](../OPEN-QUESTIONS.md). This experiment does not establish historical priority. White needs all 20 for a win. Black needs one winning response against every White continuation.

| Black reply | Start of White's strategy | Expanded nodes | Certificate |
|---|---|---:|---|
| b6 | 2.c5 bxc5 | 97,546 | [JSON](plus/c2c4b7b6.json.gz) |
| d6 | 2.c5 dxc5 | 431 | [JSON](plus/c2c4d7d6.json.gz) |
| e5 | 2.b4 Bxb4 | 768 | [JSON](plus/c2c4e7e5.json.gz) |
| f5 | 2.e4 fxe4 | 289,590 | [JSON](plus/c2c4f7f5.json.gz) |

Use **`bash bench/c4root/check.sh`** from the project root with C++23, Bash and gzip. The script generates all 20 legal replies and checks the archived trees with tests/replay.cpp. This includes mandatory capture, non-royal kings, stalemate victory, path repetition and draw clock checks. Smaller proofs for d6 and e5 already exist in [Frontier](../frontier/results/openings/).

## How the proof search works

1. Generate every legal White second move against every Black first response. Of 397 moves, 120 allow an independently checked Black win. Keep the other 277 plans.
2. Generate all Black responses to those plans. Collapse 5,315 paths to 3,890 searches by matching piece placement, side and effective en passant rights. Omit clocks for scheduling only. Replay every successful tree at each original FEN. The 1,716 wins covered 2,405 paths.
3. Rank each White plan by the number of uncovered Black replies. Break ties in favor of more legal replies, then UCI order. Deepen the 59 distinct gaps for the best plans. Eight further wins closed two first replies. The [ranked choices](plus/best) give the Black move, uncovered replies, total replies and concatenated UCI path. These are local gaps in a single proposed plan. A single gap can contain an entire unsolved opening.
4. Pool the resulting strategies, recompute finite wins from terminals, then independently replay each completed root. Search limits never determine a draw.

[Raw trials](plus/trials.csv.gz) include repeated attempts. Searches ran on a remote GB10 host using native CPU workers. Search times overlap. The following commands reproduce the experiment in a clean Linux build directory on ARM64. The deeper build uses -mcpu=native.

```sh
bash bench/c4root/screen.sh
bash bench/c4root/lift.sh
bash bench/c4root/deepen.sh base plus
bash bench/c4root/export.sh
bash bench/c4root/check.sh
```

## Follow-up experiments

`bash bench/c4root/share.sh` builds a memory-mapped White strategy index. The file tag encodes the winner to prevent mixing White and Black pools. Tests import strategies for both colors, replay a direct hit, and reject both wrong-color combinations. It reruns the 59 gaps with the index. Worker counts differ, so wall times are unsuitable for a speed comparison.

`bash bench/c4root/split.sh` subdivides twelve gaps, including 2...e6 and 2...d6 after 1.c4 b5 2.cxb5. These experiments depend on the previous build outputs.

### What helped

The shared run recorded 484,615 successful lookups. At 95 million slots per target it solved five of the same 59 positions, all already solved in the eight-win unseeded run. An early strategy can change which continuation DFPN searches next. These trials give no reason to enable this particular index by default.

The six-ply pass solved 696 of 1,593 subsearches. Even 950 million slots each failed to settle the two selected positions after 1.c4 d5 2.cxd5 Qxd5 3.g4 Bxg4 and 1.c4 Nc6 2.b4 Nxb4 3.Qc2 Nxa2. Fifteen further retries below them also ran out of budget. For published opening guidance see [Andrejić, sections 2.6–2.23](https://perpetualcheck.com/antichess/openings.php). The d5 plan is attributed there to Taelman, with Francu credited for 1...f5 2.e4. The separate steer run follows the suggested moves against Na6, a5 and Nf6.

### Seven-piece detour

From the [Bc5 gap](../swiss), 7.Qxh7 Bxf2 8.Rxa7 Rxa7 9.Qxg7 Bxg1 10.Rxg1 Rxh2 11.Qxg8 Rxg2 12.Qxe8 Rxg1 13.Qxc8 Rxf1 14.Qxb8 Rxe1 15.Qxa7 Rxc1 16.Qxc7 Rxc7 leads to four White pawns against a rook and two pawns. After **17.b6**, seven of fourteen replies have checked White strategies. The other seven remain open. Use `bash bench/c4root/rook.sh` to reconstruct this line, solve six short cases with bounded minimax and replay the [63,617-node DFPN certificate](f6.json.gz) for 17...f6. The bounded search stores a winning depth and an unsuccessful depth per board. A depth limit never proves a loss.

For the larger trials run `bash bench/c4root/follow.sh` separately with arguments `rook`, `pair` and `steer` after the preceding stages. Those command sequences were run in stages on the research host. To export just the completed runs included here use `EXTRA='shared six b6 hold sharp pair' bash bench/c4root/export.sh`. The iterative pair and steer waves are excluded from this snapshot.

### Testing a Black win after 2...d6

The [1.c4 paper](../../papers/c4.md) explains why a complete strategy after 1.c4 b5 2.cxb5 d6 would refute the entire first move. The [11 deeper trials](d6.csv) added [3.f3 Bg4](f3.json.gz) to the earlier set. Run `bash tests/c4-evidence.sh` to audit the paper's search totals and regenerate both reply sets. It also replays the four White first-reply strategies and 12 Black strategies under 2...d6. Use `bash bench/c4root/black.sh` for a new search on ARM64 after building build/replay with the screen script.

Follow the [1.c4 proof map](../../proving-c4/) for the next branches and the combined verification command.
