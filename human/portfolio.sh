#!/usr/bin/env bash
# Randomize internal tie breaks on a scratch copy of DFPN.
set -euo pipefail
cd "$(dirname "$0")/.."
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
cp src/*.hpp src/main.cpp "$d"
sed '/^      auto start = allocate(r.count);/a\
      static thread_local std::mt19937 rng(std::stoul(std::getenv("SEED")));\
      std::shuffle(r.moves, r.moves + r.count, rng);
' src/dfpn.hpp >"$d/dfpn.hpp"
c++ -O3 -std=c++23 -include random "$d/main.cpp" -o "$d/solver"
c++ -O3 -std=c++23 human/study.cpp -o "$d/study"
export d
mkdir -p build/human-trials
seq "${TRIALS:-4096}" | xargs -P "${JOBS:-3}" -n1 bash -ec '
  n=$1
  SEED=$n "$d/solver" dfpn prove 1500000 1 <tests/openings.fen >"$d/$n" 2>"$d/$n.log"
  for i in 1 2 3;do
    sed -n "${i}p" "$d/$n" >"$d/$n.$i"
    if result=$("$d/study" "$(sed -n "${i}p" tests/openings.fen)" "$d/$n.$i" 2>/dev/null);then
      echo "$i,$n,$result"
      mv "$d/$n.$i" "build/human-trials/$i.$n.json"
    fi
  done
' _ | sort -t, -k1,1n -k5,5n -k6,6n -k4,4n -k2,2n >build/human-trials/results.csv
awk -F, '!seen[$1]++' build/human-trials/results.csv
