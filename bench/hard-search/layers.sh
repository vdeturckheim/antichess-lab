#!/usr/bin/env bash
# Rebuild the directed 4.g4 experiments. Start after waves.sh and contest.sh.
set -euo pipefail
s=bench/hard-search
"$s/direct.sh" >build/direct.csv
"$s/splitdag.sh" king 165000000 22 6 2
"$s/splitdag.sh" king2 150000000 22 6 2
"$s/splitdag.sh" king3 185000000 22 6 2
"$s/splitdag.sh" king4 165000000 22 6 2
"$s/splitdag.sh" king5 160000000 22 6 2
"$s/minimize-b4.sh"
