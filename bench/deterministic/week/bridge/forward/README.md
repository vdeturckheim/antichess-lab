# Check the longest quiet path in a single pass

The original bitboard checker was spending much of its time checking the same continuations at different draw clocks. [verify.cpp](verify.cpp) builds a graph from the original move stream, then visits its nodes in topological order. This change speeds up the **second independent check**. The first check still uses the original array implementation. Neither checker reads a tablebase.

## What has to hold

The bitboard rules regenerate every opponent choice and validate the one submitted move on each winning turn. A node is identified by exact piece planes, color, side to move and en passant marker. The hash only narrows the lookup. An edge to an active node fails. The parser rejects extra or missing decisions. Unfolded counts use checked unsigned 128-bit arithmetic.

A completed graph admits a topological order by reversing DFS completion order. All arrivals at a position then precede its departures. The worst reachable quiet clock transfers down a quiet edge by adding one. A pawn move or capture resets it. Both functions are monotone, so keeping the maximum is sufficient. The longest path transfers separately, without resets. Different histories can attain the two maxima. Each constraint has to hold on **every** history. The checker enforces the repository's conservative bounds of fewer than 99 quiet plies at any nonterminal and at most 512 plies including the prefix. Rejecting a candidate at a bound leaves its outcome open.

The prefix check conservatively compares placements and turn without en passant. Inside the graph, an en passant marker can disappear and permit a return to an otherwise identical board. When the unmarked board exists, an extra reachability check rejects a return by reversible moves. An irreversible move makes return to the original placement impossible. The linear pass refers to the clocks and depth. The extra reachability tests can visit edges again.

## Four paired CPU measurements

Each Linux GB10 ran one archived strategy four times with two sequential processes per trial. A used the old bitboard checker and B used the new one. Each trial ran the array checker first. The wall times below are arithmetic means of the two complete pairs for each implementation. Speedup divides those means. Peak KiB is the maximum GNU time RSS for any one process in each pair of trials. All summary fields had to agree including state counts and depth. Raw times, input hashes and outputs are linked by worker.

| Worker and fixture | States | Order | Old pair, s | New pair, s | Speedup | Old peak KiB | New peak KiB |
|---|---:|---|---:|---:|---:|---:|---:|
| [0](rank0/) White after 31...h2 | 1,398,212 | ABBA | 13.193 | 2.456 | 5.37× | 385920 | 276608 |
| [1](rank1/) White after 29...Kf7 | 1,588,520 | BAAB | 11.152 | 2.515 | 4.43× | 446848 | 323648 |
| [2](rank2/) Black after 16.Na3 | 3,015,007 | BAAB | 35.008 | 4.215 | 8.31× | 852992 | 623104 |
| [3](rank3/) Black after 16.Bb5 | 1,035,260 | ABBA | 2.770 | 1.327 | 2.09× | 289472 | 211328 |

Workers were shared with other searches. These small samples measure replay of already assembled strategies. On worker 2 we also repeated the longer archive scripts. [16.Na3](../../recovery/strike/ten-g3/pilot/partition/na3/) went from 93.23 to [26.34 s](fast-na.time), [18.Bc8](../../recovery/strike/ten-g3/pilot/partition/nh3/bc8/) from 66.24 to [39.60 s](fast-bc.time). The assembled streams matched byte for byte. These are single before/after runs with decompression and assembly, excluding discovery. They give no speedup estimate for solving 1.c4.

## Reproduction

Use Linux, C++23, Bash 5, GNU time and utilities, zstd, SQLite development headers and Cargo. From the repository root run the following for each rank, changing `r` from 0 through 3. Use a fresh directory each time. No CUDA device or WDL files are needed.

```bash
week=bench/deterministic/week
f=$week/bridge/forward
p=$week/recovery/strike/ten-g3/pilot
t=$(mktemp -d)
bash "$week/build.sh" "$t/week"
bash "$p/build.sh" "$t/pilot"
r=0
nice -n13 bash "$f/reproduce.sh" "$t/week" "$t/pilot" "$t/test" "$r"
```

The [driver](reproduce.sh) builds both colors and runs [boundary tests](test.cpp), including 1,000 seeded comparisons with exhaustive path enumeration on small graphs. It also runs [stream tests](negatives.sh), reconstructs the fixture, reruns the timing sequence and checks the digest and output against the recorded result. Use `$t/test/stage/week`, `$t/test/stage/white` or `$t/test/stage/pilot` with existing replay scripts. The [overlay](stage.sh) leaves the original builds intact.

For a real clock failure, the [25...h6 repair](../../calibration-comparison/deep/extension/c6/bc8/follow/shared/) produced an invalid stream with 2,624,012 decisions. We checked that stream and its repair with the same full prefix on worker 3. [Both rejected the first and accepted the second](risk/times), agreeing on [4,036,975 states](risk/forward-repairtest). Columns are checker and case, elapsed seconds, peak KiB and exit code. The rejected stream is regenerated by the repair experiment with local tables. It is excluded from the proof archive.
