#!/usr/bin/env bash
# First two Black move hints from Antichess Solution Explorer where the
# intervening White capture is compulsory. No hints beyond these prefixes.
set -euo pipefail
export BLACK_DEPTH=96
run=bench/hard-search/split.sh
"$run" 8 95000000 20 6 0 7 e7e5
"$run" 8 95000000 20 6 0 6 g8h6
"$run" 8 95000000 20 6 0 5 c7c5 b4c5 a7a5
"$run" 2 430000000 22 6 0 4 g7g5 h4g5 f8h6
