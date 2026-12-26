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
