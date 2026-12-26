# Four opening searches and a unique rook sacrifice

[Try the puzzle first](puzzle/README.md). It has 31 legal moves, one winning move and a fully forced defense throughout our winning line. Both en passant captures can occur in a single game. Independent replay covers all 30 losing moves.

## What the screen settled

We searched below 1.a4, 1.b3, 1.g3 and 1.g4. **No first move was settled.** A wide proof-number search retried 55 two-ply positions left unresolved by the openings screen. All remained unknown at 100 million slots each. We then expanded 162 unknown positions in the earlier third wave, deduplicated to 3,012 immediate children and proved 1,150 wins for the player to move. These divide into 246 under a4, 274 under b3, 530 under g3 and 100 under g4. No parent had all replies refuted by this pass.

Follow-ups split promising positions, retried stalled searches and tested alternatives to winning moves. The 8.c3 and 8.c4 routes to the puzzle share a single position after the compulsory capture. Following 9.Nxc3, we have White strategies against 13 of 18 moves, including 9...a5 from the deeper pass. The other five need more work. A verified winning reply only rules out that particular opposing move.

Across **6,499 trials**, we independently replayed **2,888** wins at different full FENs, totaling 8,002,008 nodes. Of these, 2,869 FENs were outside the winning rows in the 16 earlier frontier result sets. This comparison includes clocks and en passant fields, excludes positions inside proof trees and makes no assertion of historical priority. The remaining 3,611 trials are inconclusive, including retries. The native CPU workers on one remote GB10 reported 23,393,829,433 expansions and 6,332 summed worker seconds, overlapping in wall time. Independent replay is separate.

[Inputs](input.tsv) · [Measurements](trials.csv) · [Proofs](trees.tar.gz)

## Replay and reproduce

From the repository root on Linux with GNU tools and C++23, use the following for quick verification. The puzzle also has a standalone script.

```sh
mkdir -p build
c++ -O3 -std=c++23 tests/replay.cpp -o build/replay
bash bench/fourpaths/replay.sh
bash bench/fourpaths/puzzle/replay.sh
r=bench/fourpaths
awk -f "$r/coverage.awk" bench/frontier/results/*/input.tsv bench/frontier/results/*/results.csv "$r/input.tsv" "$r/trials.csv"
```

For the complete search use `bash bench/fourpaths/run.sh` on a fresh checkout with ample RAM (123 GiB available on the test machine). This runs the stages serially and regenerates tracked output including machine-dependent timings. The research run overlapped some stages and tested the individual scripts separately. Stages use the original move order and fixed row indices. Run names and row numbers join measurements to the corresponding JSON files. Keys concatenate UCI moves from the starting position. The verifier starts from the supplied FEN, rejects nonterminal cycles and applies the project's conservative clock bound.
