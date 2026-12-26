#!/usr/bin/env bash
# Same White specialization as bench/knight/white-dag.sh.
set -euo pipefail
s=bench/hard-search
d=${1:?output directory}
mkdir -p "$d"
sed 's/== bool(n.pos.side)/== !bool(n.pos.side)/' "$s/strategy.hpp" >"$d/strategy.hpp"
sed -e 's/enemy == bool(p.side)/enemy == !bool(p.side)/' \
    -e 's/if (p.side) {/if (!p.side) {/' \
    -e 's/p.side ? "win" : "loss"/p.side ? "loss" : "win"/' \
    -e 's/White terminal win/Black terminal win/g;s/Black move/White move/g' \
    "$s/check-dag.cpp" >"$d/check-dag.cpp"
cp "$s/discount.cpp" "$d/discount.cpp"
flags=(-std=c++23 -O3 -mcpu=native -I"$s")
c++ "${flags[@]}" "$d/check-dag.cpp" -o "$d/check"
if [[ ${CHECK_ONLY:-0} == 1 ]]; then exit 0; fi
c++ "${flags[@]}" -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE -DGUIDED_ORDER -DFAIRY_ORDER "$d/discount.cpp" -o "$d/solve"
