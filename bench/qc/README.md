# The 5.Qc2 bottleneck

After **1.c4 b5 2.cxb5 e6 3.Nc3 d5 4.Nxd5 Qxd5**, the [first screen](../openhunt/) verified Black wins against 20 of 21 replies. After **5.Qc2** Black must capture on b5, a2, d2 or g2. We still have no certificate for this root.

The clearest remaining plan is **5...Qxb5**. White has two captures.

* **6.Qxh7 Rxh7**. We proved Black wins after 17 of the 18 legal White moves. **7.b4** remains. The other Black captures at move six, Qxb2 and Qxe2, have White winning strategies.
* **6.Qxc7 Qxb2**. We proved Black wins after three of five White replies. **7.Qxc8 and 7.Qxb8** remain. The alternative 6...Qxe2 has a verified White win.

These are conditional branches of one possible Black strategy. The unresolved moves could refute it. Search the three remaining positions separately, then assemble and replay a complete certificate before changing the root status.

The [531 trials](trials.csv) used 5,259,971,354 expansions and 965.61 summed worker seconds on a remote GB10 CPU. We independently replayed 190 winning trees containing 601,358 expanded nodes. The other 341 attempts are inconclusive. The three toughest positions each received another 280 million slots without resolution. [Inputs](input.tsv) · [Strategies](trees.tar.gz)

Run the standalone replay from the repository root. A fresh search with C++23 and GNU tools is available via `bash bench/qc/all.sh`, which writes new measurements and archives. The research run used the same stages individually.

```sh
mkdir -p build
c++ -O3 -std=c++23 tests/replay.cpp -o build/replay
bash bench/qc/replay.sh
bash bench/qc/tally.sh
```

The tally combines this report with [the other four openings](../fourpaths/) and [the first two](../openhunt/). It uses the 16 earlier result sets listed in the script. A placement plus side to move ignores clocks and en passant rights and therefore intentionally merges some distinct game states.
