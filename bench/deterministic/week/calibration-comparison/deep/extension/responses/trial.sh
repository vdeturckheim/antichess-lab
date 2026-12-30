#!/usr/bin/env bash
# Measure every White second move from a separate, cold search.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 && $2 =~ ^[0-3]$ ]] || { echo 'usage: trial.sh WEEK_BIN RANK NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")"/../.. && pwd)
repo=$(cd "$d/../../../../.." && pwd)
w=$(realpath "$1")
mkdir "$3";cd "$3"
# Reuse the same instrumentation with Black to move. All move rules,
# proof predicates and verifiers are unchanged.
sed 's/if(root.board.side) throw std::runtime_error("need White move")/if(!root.board.side) throw std::runtime_error("need Black move")/' "$d/../trace.cpp" >trace.cpp
c++ -std=c++23 -O3 -I"$repo" -I"$repo/bench/hard-search" -I"$w/jobs" trace.cpp -o trace
ulimit -c 0;ulimit -v 4800000
awk -v r="$2" '(NR-1)%4==r' "$d/roots" >parents
"$w/check" --positions <parents |"$w/expand" |cut -f1 |sort >roots
bash "$d/batch.sh" run roots 1600000
bash "$d/extension/responses/collect.sh" "$w" "$PWD"
