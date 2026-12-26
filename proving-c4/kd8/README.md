# Twelve White wins below 11...Kd8 12.Kd1

The [first batch](first-wave.csv) tried 11...Kd8 itself and 26 unresolved positions in one proposed continuation. Twelve positions produced explicit White strategies. The [independent replay](replay.csv) visits 158,311 states summed across them. These results do not settle the whole variation.

From the repository root on Linux with Bash and C++23, regenerate the legal approach and replay each strategy from its FEN including the quiet clock.

```bash
mkdir -p build
c++ -O3 -std=c++23 bench/hard-search/paths.cpp -o build/paths
bash bench/knight/white-dag.sh
bash proving-c4/kd8/replay.sh >build/kd8.csv
diff proving-c4/kd8/replay.csv build/kd8.csv
```

The [IDs](ids) select rows by the second CSV field. The third field is a UCI path from the initial board. Missing certificates are unknown. Composition requires checking the whole strategy including repetition history.
