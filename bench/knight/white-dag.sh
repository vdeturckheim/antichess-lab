#!/usr/bin/env bash
# The stream records a move only for the proving side. Specialize the
# existing Black-only interface for White, retaining the independent
# verifier's legal-move, cycle, en passant and clock checks.
set -euo pipefail
d=build/knight
s=bench/hard-search
mkdir -p "$d"
sed 's/== bool(n.pos.side)/== !bool(n.pos.side)/' "$s/strategy.hpp" >"$d/strategy.hpp"
sed -e 's/enemy == bool(p.side)/enemy == !bool(p.side)/' \
    -e 's/if (p.side) {/if (!p.side) {/' \
    -e 's/p.side ? "win" : "loss"/p.side ? "loss" : "win"/' \
    -e 's/White terminal win/Black terminal win/g;s/Black move/White move/g' \
    "$s/check-dag.cpp" >"$d/check-dag.cpp"
sed 's/bool(p.side)/!bool(p.side)/g' "$s/join-dag.cpp" >"$d/join-dag.cpp"
cp "$s/discount.cpp" "$d/discount.cpp"
flags=(-O3 -std=c++23 "${ARCH_FLAGS:--mcpu=native}" -I"$s")
c++ "${flags[@]}" "$d/check-dag.cpp" -o "$d/check"
c++ "${flags[@]}" "$d/join-dag.cpp" -o "$d/join"
c++ "${flags[@]}" -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE "$d/discount.cpp" -o "$d/solver"
"$d/solver" --test
