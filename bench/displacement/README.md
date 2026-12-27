# Rebuilding White strategies after a piece moves

**1.c4 experiment, 26 December 2026.** This tests whether an old strategy can help on a board that differs by the location of a piece. The practical result is broader coverage, with no demonstrated improvement in overall time to a verified opening proof. These methods were designed for this experiment. Historical priority is untested.

## Why try this?

In the [16.Ra3 line](../../proving-c4/kd8/ra3/) Black can offer the bishop on c3 or a1. The forced rook captures lead to similar positions. The rook’s square changes the legal captures, so copying a verdict would be unsound. Instead we copy **positions**, regenerate their legal moves and retain only strategies that reach terminal wins. The other idea we tested was to make two different starting positions reach a common continuation deliberately.

The existing [pool builder](../hard-search/fuse.cpp) already shares exact wins. Reusing search work between workers also has precedent in [Čížek et al., section 5.2](https://arxiv.org/html/2511.10339v1#S5.SS2). Their experimental games and hardware differ from ours.

## Experiment 1 • Displaced pieces

The [input archive](positions.tar.zst) contains 3,101 replayed White strategy files, their starting FENs and 6,703 remaining tasks from the same search. There are 5,228 distinct target FENs. Multiple move orders can describe one board. These tasks were selected by the search, without a random holdout.

1. Recheck all input streams. Combine their exact states and add each query and its legal successors.
2. In the experimental arms, take each original graph vertex and place one specified piece on a different empty square. Never move it onto the en passant square. These hypothetical vertices are suggestions without assigned outcomes.
3. Regenerate legal edges. Start from terminal White victories. Propagate a finite cost to a White node when one child is won and to a Black node only when every legal child is won. Missing children never count as wins. An unsupported cycle cannot initiate propagation.
4. Extract a finite strategy for each successful query. Replay it at its actual quiet clock with the independent array checker. A rejected stream receives no credit.

| [Graph variant](test.cpp) | Checked tasks | Distinct target FENs | Seconds |
|---|---:|---:|---:|
| [0 • Exact states plus query edges](mode0.txt) | 154 | 135 | 2.72 |
| [1 • White rook a1 ↔ c3](mode1.txt) | 157 | 138 | 3.44 |
| [2 • Also Black rook on rank eight and king near e7](mode2.txt) | 204 | 178 | 8.98 |
| [3 • Infer 24 substitutions from query pairs](mode3.txt) | 197 | 174 | 9.06 |
| [4 • Combine the two substitution lists](mode4.txt) | 218 | 192 | 11.71 |

Mode 3 removes one man from each target in turn, groups matching remainder boards with the same removed piece type and color, and ranks square pairs by the number of matching groups. Its most frequent pair was the white rook on a1 versus c3. Only one substitution is made per original position. The mode files give task ID, unfolded node count and distinct states. Times are a single GB10 run from process start through generation and in-process checking, excluding the second external replay. Compilation, concurrent load and caching were not controlled. The combined version bought 57 more distinct target FENs at higher cost. None of the five graphs directly solved a member of the difficult subset below.

## Experiment 2 • Can DFPN finish the harder cases?

We selected 179 still-open tasks from the active search queue. Each run had the same 43 million arc limit, move order, depth policy, discount and table size. Different amounts of concurrent work make CPU timings descriptive. The cold run was an existing unsuccessful round used to select the tasks, so this comparison cannot estimate the general benefit of caching.

| Arm in [raw measurements](hard.csv) | Independently verified wins | Sum of search CPU seconds |
|---|---:|---:|
| hunt • original cold round | 0 | 1,423 |
| freeze • previously checked graphs only | 2 | 1,980 |
| control • mode 0 as a lookup table | 3 | 1,827 |
| lifted • mode 2 as a lookup table | 3 | 1,907 |

The last two arms solved the **same three positions**. Pool construction, separate replay and queue time are excluded from search CPU seconds. No arm established a complete defense at move 16. The raw outcome column is based on the checker, including when the search skipped JSON export. A zero indicates no accepted White certificate.

One example illustrates why a second control matters. After 16...Bc3 17.Rxc3 Kd8 18.Rd3 Rg8, White wins with **19.Rxd8**. Both the original cold search and the frozen input pool exhausted their arc limits. The mode 2 run used 34,297,802 arcs and 9.67 CPU seconds. Mode 0 needed 41,449,875 arcs and 8.21 seconds. Even on this success, fewer arcs did not imply less time. All three mode 2 [streams](wins/) are included. Their roots are separate from the 218 above.

## Experiment 3 • Make two routes meet

[meet.cpp](meet.cpp) tries legal White moves, follows compulsory moves until a choice, and groups identical board, side, en passant and quiet-clock states reached from different sources. The [routes](routes.tsv) describe 22 groups involving 26 different source positions in the hard subset. We tried [one continuation per group](groups.tsv) after the first two half-moves. For three-ply routes the last move is forced. With budgets of 4 million then three runs of 43 million arcs, no group produced an accepted White strategy. No group is classified as a draw or a Black win.

The most useful next test is to choose which substitutions to construct **before** expanding the entire graph. Rank them by the number of missing defenses they could cover, then test on a fresh batch. The current method spends too much time constructing states that no target needs.

## Reproduction

Run from the repository root with Bash, Linux, C++23 and zstd. Tested on Arm GB10. The build uses the existing White specialization. Allow several GB of memory for graph construction and additional headroom per DFPN worker.

```sh
bash bench/displacement/run.sh
JOBS=4 bash bench/displacement/hard.sh
# To replay a single benchmark job in all four arms
ONLY_ID=x2g5e7d8e7a2a3g7c3a3c3e7d8c3d3h8g8 bash bench/displacement/hard.sh
```

The first command compares all five lists, replays every resulting stream in a separate process, checks the three saved hard certificates and regenerates the route groups. The second rebuilds the lookup tables and reruns DFPN. Input IDs start with the campaign label x2g5e7d8e7a2a3. The rest is the UCI path from 16.Ra3. Certificates start at the recorded FEN with no earlier repetition history. The approach to each hard position includes a rook capture after Ra3. To use any result higher up, the combined strategy must still pass replay from its parent.
