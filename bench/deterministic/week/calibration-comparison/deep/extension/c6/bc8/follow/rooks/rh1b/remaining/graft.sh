#!/usr/bin/env bash
# Generate the 34.Kc4 candidate with the checked Kc2 and h6 streams first.
# This script runs in the fresh discovery directory supplied by discover.sh.
set -euo pipefail
p=$(realpath "$1")
key=$2
here=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_SOURCE:-$here}
while [[ ! -e "$week/bridge/join.cpp" ]];do
    [[ $week != / ]] || { echo "run inside antichess-lab" >&2;exit 2; }
    week=$(dirname "$week")
done
repo=$(realpath "$week/../../..")
src=$week/recovery/strike/ten-g3/pilot
cc=( "${CXX:-g++}" -std=c++23 -march=native -I"$repo" )
"${cc[@]}" -O2 -DNDEBUG -DJOIN_TEMPLATE "$week/bridge/join.cpp" -o template

# Decode the earlier stream before adding new hints. With PILOT_MERGE=first
# a proposed move cannot replace an earlier action at a transposition.
# Only the temporary translation unit changes. Both checkers stay untouched.
awk '
  /^    prescribe\(s, key, root, argv\[2\]\);$/ {call=$0; ++removed;next}
  /^    s.out.open/ {if(removed!=1)exit 1;print call; ++inserted}
  {print}
  END{if(removed!=1||inserted!=1)exit 1}
' "$src/finish.cpp" >after.cpp
"${cc[@]}" -O3 -DPILOT_PACKED -I"$p" -I"$src" -I"$repo/bench/hard-search" \
  -I"$week/bridge" -I"$week/recovery/forcing/guide" after.cpp \
  "$p/cargo/release/libleaf_guide.a" -ldl -pthread -o after

for n in 2 3;do
    mkdir "$n"
    awk -v n="$n" 'NR==n{print $1 "\t1"}' "$here/../verified.tsv" >"$n/manifest"
    zstd -dc "$here/../$n.zst" >"$n/1.dag"
done
./template "$key" /dev/null /dev/null skeleton 2/manifest 2 3/manifest 3 >gaps
printf '%s\n' "$key"{c4b4,c4b5,c4c5,c4d4,c4d5} |cmp - <(cut -f1 gaps |sort)
for m in c4b4h2h1n c4b5h2h1n c4c5e6c5 c4d4e6d4 c4d5h2h1n;do
    cap=10200000
    if [[ $m == c4b?h2h1n ]]; then cap=4700000;fi
    "$p/pilot" "$key$m" 4 "$cap" 14 0 >>plan 2>>pilot.log
done
PILOT_RESUME_MOVES="$PWD/skeleton/unfinished" ./after "$key" plan 22500000 first >stats 2>log
