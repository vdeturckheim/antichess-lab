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
"$run" 6 100000000 20 6 0 5 c7c5 b4c5 a7a5 c5c6 b8c6
bench/hard-search/trial.sh 4 6 350000000 22 7 0 g7g5 h4g5 f8h6 h1h6 g8h6 g5h6
"$run" 5 120000000 20 6 0 4 g7g5 h4g5 f8h6 h1h6 g8h6 g5h6 e8f8
refine=bench/hard-search/refine.sh
"$refine" 7 95000000-20-6-0-b96 4 300000000 22 7 0 e7e5
"$refine" 6 95000000-20-6-0-b96 4 340000000 22 6 2 g8h6
"$refine" 5 100000000-20-6-0-b96 4 340000000 22 6 2 c7c5 b4c5 a7a5 c5c6 b8c6
CORES="5 6" "$refine" 4 120000000-20-6-0-b96 2 330000000 22 6 2 g7g5 h4g5 f8h6 h1h6 g8h6 g5h6 e8f8
CORES="5 6 8 16 17 18" bench/hard-search/survey.sh 115000000 20 6 0 bench/hard-search/h4.lines
survey=bench/hard-search/survey.sh
CORES="5 6 8 9 15 16 17 18 19" BLACK_DEPTH=110 "$survey" 140000000 21 6 0 bench/hard-search/deeper.lines
CORES=4 WORKER=0 BLACK_DEPTH=112 "$survey" leaf 580000000 22 6 2 4 g7g5 h4g5 f8h6 h1h6 g8h6 g5h6 e8f8 c2c4 c7c5 b2b4 c5b4 c4c5
bench/hard-search/assemble.sh 4
CORES="0 1 3" BLACK_DEPTH=110 "$survey" 90000000 20 6 0 bench/hard-search/guided.lines
CORES="5 6 8 9 15 16 17 18 19" "$survey" 180000000 22 6 0 bench/hard-search/drill.lines
CORES="5 6 8 9 15 16 17 18 19" BLACK_DEPTH=100 "$survey" 130000000 21 6 0 bench/hard-search/next.lines
