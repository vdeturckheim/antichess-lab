#!/usr/bin/env bash
# Specialize the existing independent DAG checker and writer for White.
set -euo pipefail
source bench/swiss-white/common
s=bench/hard-search
mkdir -p "$d"
sed -e 's/bool(p.side)/!bool(p.side)/g' -e 's/if (p.side)/if (!p.side)/g' \
    -e 's/(p.side ?/(!p.side ?/' -e 's/White terminal/Black terminal/' \
    -e 's/Black move/White move/g' "$s/check-dag.cpp" > "$d/check-white.cpp"
sed 's/== bool(n.pos.side)/== !bool(n.pos.side)/' "$s/strategy.hpp" >"$d/strategy.hpp"
flags=(-std=c++23 -O3 -I"$s")
c++ "${flags[@]}" "$d/check-white.cpp" -o "$d/check-white"
if [[ ${1:-} == replay ]];then exit 0;fi
cp "$s/discount.cpp" "$d/discount.cpp"
c++ "${flags[@]}" "${ARCH_FLAGS:--mcpu=native}" -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE "$d/discount.cpp" -o "$d/solver-white"
"$d/solver-white" --test
sed -e 's@build/contest/frozen@build/hunt/solver-white@g' \
    -e 's@build/check-dag@build/hunt/check-white@g' \
    -e 's/side == black/side == white/' \
    -e 's/echo "graph,/echo "whitegraph,/' "$wave" >"$d/white-wave"
chmod +x "$d/white-wave"
sed -n '2,3p' "$d/sw20/list" | cut -d' ' -f2- | MOVE_ORDER=0 DEPTH=20 "$d/white-wave" sw22 330000000 22 8 2 white
