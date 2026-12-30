# The last gap before the 20.e4 result

This is a reproducible **incomplete** checkpoint. The 14.Ke3 strategy against 15...Rd8 had one uncovered position after combining ten White wins at 19.Rxb1. The outstanding move was **19...Kf6**. The [subsequent proof](../kf6/) uses 20.e4.

The [ten inputs](manifest) combine the [first six wins](../rxb1/), [19...Ke6](../rc8/extra/), [19...a6](../a6/), [19...Ke8](../ke8/) and [19...Kf8](../kf8/). These certificates have 27,295,774 decision records before merging. Different histories may use the same positions.

The offline script regenerates all eleven legal moves, checks the [stream hashes](digest), replays the ten complete strategies with two independent checkers and joins them with the earlier captures on g1. The reported [coverage](coverage) is the full history through 15...Rd8, a zero completion flag and a single gap. Its [original assembly](time) took 116.57 seconds. [Rebuilding the ten inputs, checking and joining them](rebuild.time) took 189.90 seconds.

```bash
w=bench/deterministic/week
g=$w/armsprint/g5
t=$(mktemp -d)
CERT_NODES=2000000 bash "$w/build.sh" "$t/week"
bash "$w/recovery/pawn/nh4/build.sh" "$t/week" "$t/white"
bash "$g/rc8/replay.sh" "$t/week" "$t/white" "$t/checked"
bash "$g/ten/assemble.sh" "$t/week" "$t/white" "$t/checked" "$t/ten"
```

The setup needs a Linux C++23 compiler, Bash, GNU tools, SQLite and zstd development headers and the zstd CLI. It uses neither WDL tables nor GPU code. For repeated assembly after a successful replay, setting `RECHECK=0` skips the duplicate replay of the same ten input files. Digest validation remains enabled.
