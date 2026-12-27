# White strategies below 11...Kd8 12.Kd1

[Compare all 26 White choices](candidates/) after 11...Kd8. The independent replay includes eleven Black refutations and the complete opening history.

**[12...Kc7 is covered by 13.Bg5](kc7/)** under the checked WDL assumptions. The campaign now covers 20 of 22 Black replies to 12.Kd1. The remaining defenses are 12...Nc5 and 12...g5.

The [table-assisted replay](conditional/) covers 12...Nc5 13.bxc5 Kd7 and three other paths, including a transposition. The full 12.Kd1 strategy remains open.

The [16.Ra3 experiment](ra3/) covers 24 of 26 replies in a continuation shared by 12...Nc5 and 12...g5. The newly joined strategy against 16...Kd6 also covers a king move in each remaining bishop line. The two defenses 16...Ba1 and 16...Bc3 remain open.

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
