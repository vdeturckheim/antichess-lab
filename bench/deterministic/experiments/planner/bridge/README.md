# A verified Black win after 10.g4

The [74,806-byte strategy](union.dag.gz) proves a Black win in antichess after the exact history below. **1.c4 remains open.** The certificate proves a tactical branch and makes no claim of historical novelty.

```text
1.c4 b5 2.cxb5 d6 3.Qc2 Bb7 4.Qxh7 Rxh7 5.f3 Rxh2
6.Rxh2 Bxf3 7.exf3 Nc6 8.bxc6 Qc8 9.Rh6 Nxh6 10.g4
```

Black starts with **10...Qxg4**. The published strategy visits 150,780 distinct positions and specifies 67,088 Black moves. Its longest continuation has 104 plies. Counting a shared subtree at each occurrence gives 120,440,501 nodes. That last count is a property of this strategy. It measures neither search effort nor how much of the opening remains.

## The decisive branches

After 11.fxg4 Nxg4 12.Kf2 Nxf2 13.Bd3 Nxd3, the missing reply was 14.b3. After 14...Nxc1 two of the ten White choices were open in the [old book](../tactics/).

* **15.a3 Nxb3** leads to a useful transposition. Both 16.Nc3 Nxa1 17.Ne2 and 16.Ne2 Nxa1 17.Nc3 are answered by 17...d5. The [full 15.a3 certificate](../tactics/a3.tsv.gz) has 154,742 nodes. Searching 17...f5 had led to a much harder subproblem.
* **15.a4 Nxb3 16.Na3 Nxd2 17.Nf3 Nxf3 18.Re1 Nxe1 19.Nc2 Nxc2 20.a5 Rb8 21.a6 Rb7 22.axb7** leads to two successful strategies. After 22...Kd7 23.cxd7 Ne3, White can promote to a king. Exporting a graph let us verify the [24.b8=K branch](../k3/) that had exceeded the ordinary tree extractor. The alternative 22...f6 has certificates for all five promotions, including a second difficult king promotion.

[The joiner](join.sh) combines the checked deep strategy with all off-path White replies. The [first input set](siblings.tsv.gz) contains 102 full-history certificates with 288,788 replay nodes. The second uses 93 of them plus the strategy at 22.axb7 assembled from [three smaller replies](f6.tsv) and the king and queen [strategy streams](../k3/). Search does not need to rediscover an entire parent when one of these proofs becomes available.

| Strategy after 10.g4 | Distinct positions | Black choices | Expanded tree | Maximum plies |
|---|---:|---:|---:|---:|
| [First join](g4.signs) | 154,992 | 69,115 | 884,265,771 | 122 |
| [Alternative join](shorter.signs) | 150,968 | 67,140 | 132,210,722 | 104 |
| [Recombined](union.signs) | 150,780 | 67,088 | 120,440,501 | 104 |

Combining the two strategies reduced the expanded count by 86.4% relative to the first join. Distinct positions fell only 2.7%. The minimizer optimizes the expanded tree within the available graph. A global minimum has not been established.

## Where this leaves 1.c4

| Decision | White replies with a checked Black win | Open White replies |
|---|---:|---|
| After 8...Qc8 | 26 of 28 | 9.Ba6, 9.Rh6 |
| After 9.Rh6 Nxh6 | 20 of 21 | 10.Ba6 |
| After 9.Ba6 Qxa6 10.Rh6 Nxh6 | 16 of 17 | 11.b3 |

The order 9.Rh6 Nxh6 10.Ba6 Qxa6 reaches the same board. Histories must still be replayed separately. The counts use [prefix certificates](prefix.tsv.gz), [16 responses](ba16.tsv.gz) and the new 10.g4 graph. Settling 11.b3 for Black would let us try both joins. Earlier defensive choices remain separate obligations.

## Reproduce without a GPU

At the repository root, use Linux with Bash, GCC supporting C++23, gzip, GNU coreutils and awk.

```bash
w=$(mktemp -d)
bash bench/deterministic/build.sh "$w/bin"
bash bench/deterministic/experiments/planner/bridge/verify.sh "$w/bin"
```

The final graph is a depth-first stream of Black UCI choices on first visits. White replies are regenerated in lexical UCI order. The [square-board checker](path.cpp) and [bitboard checker](audit.cpp) both begin at the initial board. Each validates the path, compulsory captures, all promotions, terminal outcomes, cycles, en passant and quiet-move limits. Both reject deleted and illegal moves and trailing data. Replay requires neither a tablebase nor a search cache. The script also rebuilds both initial joins and checks the final stream byte for byte.
