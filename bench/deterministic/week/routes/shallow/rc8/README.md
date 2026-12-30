# Two gaps in a White strategy against 7...Rc8

**7...Rc8 is open.** This study follows the [two capture orders after 3.Qa4](../a6/). Under the 3...Na6 history, the following White strategy handles all but two Black replies. Black might have a defense in either gap. White might also have a different winning strategy.

```text
1.c4 b5 2.cxb5 d6 3.Qa4 Na6 4.Qxa6 Bxa6 5.bxa6 Qb8
6.b3 Qxb3 7.axb3 Rc8 8.Nf3 g5 9.Nxg5 h6 10.Nxf7 Kxf7
11.e4 d5 12.exd5 Ke6 13.dxe6 Rh7 14.Ra3 Nf6
15.g4 Nxg4 16.h3 Nxf2 17.Kxf2

8  . . r . . b . .
7  p . p . p . . r
6  P . . . P . . p
5  . . . . . . . .
4  . . . . . . . .
3  R P . . . . . P
2  . . . P . K . .
1  . N B . . B . R
   a b c d e f g h
```

**17...Ra8 and 17...Re8** remain. The count refers to uncovered histories in a specific proposed strategy. It does not imply a percentage of work finished.

* [76 inputs](run76/) left only the decision after 13...Rh7. We tried 14.Ra3, 14.Na3 and 14.b4. The selected 14.Ra3 strategy beats 11 of 12 replies outright and continues against 14...Nf6.
* [95 inputs](stats) covered the line through 17.Kxf2 except ...Ra8, ...Re8 and ...Rf7. The two independent checkers replayed each component from its own complete opening history. The [merged traversal](run95/unresolved) visited 9,072,056 states.
* **17...Rf7 loses to 18.exf7**. After 18...h5, White has 19.h4. The 19 component strategies in [this manifest](rf7/manifest) produced one [certificate](rf7/strategy.zst) of 3,252,064 states and 2,056,449 White decisions. It passed both checkers under both capture orders. The [96-input traversal](rf7/unresolved) visited 9,294,646 states and left the two gaps above.

The other history begins 3...Ba6 4.Qxa6 Nxa6. Only the new ...Rf7 certificate here is claimed under both histories. A complete parent must still be replayed in full, including all prefix repetition and quiet clock checks.

## A faster way to combine proofs

[stitch.cpp](stitch.cpp) reuses the exact board keys and move ordering of the [certificate codec](../../../recovery/strike/ten-g3/pilot/ranks.cpp). One table stores a traversal number per board. The number changes for each input stream, so the same position appearing in two files consumes its moves in both. At a winning decision the merger keeps the shortest available continuation by maximum depth, breaking ties by move order. It rejects conflicting unproved prefix decisions. An active revisit fails, and an uncovered choice returns exit code 2. **Discard the output on any nonzero exit.** Even on success the output is a proposal until both independent replay tools accept it.

We compared single-process CPU assembly on shared GB10 hosts. Each pair used identical decoded files on the same host. Timings include reading and merging, excluding search, decompression and external replay. The 11-input case is a separate complete [19.Rxb1 benchmark](../../../armsprint/g5/rd8/). The merged streams matched byte for byte, and both verifiers accepted 10,651,825 states. Both mergers located the same gap on the 76-input case.

| Inputs | Existing join, seconds | Stitch, seconds | Speedup | Peak RSS in KiB, first pair |
|---|---:|---:|---:|---:|
| [11 complete](eleven/) | 110.36 / 121.63 | 28.42 / 30.89 | 3.88× / 3.94× | 3,217,984 → 422,208 |
| [76 incomplete](run76/) | 42.01 / 42.18 | 10.31 / 9.90 | 4.07× / 4.26× | 2,096,576 → 302,400 |

Two samples per workload give no estimate of overall opening search acceleration. The recorded time fields are elapsed seconds, user seconds, peak RSS in KiB and exit status.

## Reproduce offline

From the repository root on Linux with Bash, GNU tools, GNU time, C++23, SQLite and zstd development files and the zstd CLI, run

```bash
w=bench/deterministic/week
d=$w/routes/shallow/rc8
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$d/test.sh" "$t/week" "$t/white" "$t/test"
bash "$d/replay.sh" "$t/white" "$t/checked"
bash "$d/extend.sh" "$t/white" "$t/checked" "$t/extended"
bash "$d/compare76.sh" "$t/white" "$t/checked" "$t/bench76"
```

For the complete timing test follow the [eleven-input rebuild](../../../armsprint/g5/rd8/#rebuild-from-all-eleven-inputs) using a separate temporary directory for that study. Pass its rebuilt directory, containing manifest and children, as the second argument to `bash "$d/compare.sh" "$t/white" REBUILT_DIRECTORY "$t/bench11"`.

The [bundle](streams.zst) concatenates 95 rank streams in stats order with byte counts from lengths. Decoding checks each digest. The stats rows contain the six replay fields (history, winner relative to side to move, expanded count, distinct states, decisions, height), five native completion counters, and three time records for completion and the two checkers. Zero lengths are possible when all moves are forced. No third-party tables or live services are needed.
