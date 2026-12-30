# Black refutes 17.d4 and 21 sibling moves

**Update.** [All seven remaining moves lose](next/). Joining these results to the proof below gives a Black win back to 12.Qxc7. Only 12.Qxf8 remains outside the Black wins after 11.Qxe7 Rxf2.

The [earlier GPU proof](../overflow/) covered one line from 19.Qa5. We went back to this position.

```text
1.c4 Nc6 2.Qb3 Nb4 3.Qxb4 d5 4.cxd5 Qxd5 5.Qxb7 Qxg2
6.Qxa8 Qxh2 7.Qxc8 Qxf2 8.Kxf2 g5 9.Rxh7 Rxh7 10.Qxe8 Rh2
11.Qxe7 Rxf2 12.Qxc7 Rxf1 13.Qxa7 Rxc1 14.Qxf7 Rxb1
15.Qxg8 Rxa1 16.Qxf8 Rxg1
```

**17.d4 loses to 17...g4.** The assembled strategy covers all 28 legal White moves on turn 18, including every White reply to 18.Qc5 g3. It replays 4,769,740 nodes from 95,213 distinct states. The same pawn thrust also wins after 17.a3, 17.a4, 17.b3 and 17.d3. Seventeen short queen losses are in [short.tsv](short.tsv).

Seven moves out of 29 remain unclassified here. They are 17.b4, 17.e3, 17.e4, 17.Qe8, 17.Qf1, 17.Qf7 and 17.Qh8. White may also switch plans earlier. The status of 10...Rh2 remains open in this experiment.

## Verify from the initial position

Use the [week binaries](../../../../build.sh). No GPU or table files are required. The script compares two independent replays on each certificate, checks the entire legal move list, and writes the unresolved full histories to `open`.

```sh
p=bench/deterministic/week/recovery/strike/b7c7/rh2
w=$PWD/build/cluster-bin
bash "$p/replay.sh" "$w" build/rh2-replay
```

## Search again

The key change was to switch the objective to Black and enumerate White substitutes. The CPU search split at White's 18th move and again after 18.Qc5 g3. We harvested 54 full trees and one [history-aware DAG](../../../prefix/) after 18.e3 g3. The [joiner](../../../../bridge/join.cpp) chose one reply per board across those trees. Both replay programs checked its result from the exact history after 17.d4. A second CPU run regenerated the identical stream.

Build the [shared solver](../../d3/) and prefix extractor with the existing `GUIDE_LIB` static library. WDL probes stay disabled. Use fresh directories.

```sh
bash "$p/../../d3/build.sh" "$w" build/rh2-search
bash "$p/../../../prefix/build.sh" build/rh2-search build/rh2-prefix "$GUIDE_LIB"
bash "$p/again.sh" "$w" build/rh2-search/split build/rh2-prefix/emit build/rh2-again
while read -r move cap; do
    key=$(cut -f1 "$p/$move.sign")
    WDL_PIECES=0 QUIET=16 build/rh2-prefix/emit "$key" "$cap" 13 10 >"build/$move.dag"
    zstd -qdc "$p/$move.zst" | cmp - "build/$move.dag"
done <"$p/other.tsv"
```

The four additional streams start after Black plays g4. The 17.d4 stream starts one ply earlier, with Black to move. This accounts for the different signs in the replay files.
